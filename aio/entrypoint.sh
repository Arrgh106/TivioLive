#!/bin/bash
# TV Tender all-in-one: starts PostgreSQL, the app and Caddy in one container and stops them in order.
#
#   /config/secrets.env   POSTGRES_PASSWORD and APP_SECRET, generated on first start. BACK IT UP: provider
#                         logins in the database can't be read without APP_SECRET.
#   /config/postgres      the database (PostgreSQL 17)
#   /config/backups       dumps written by `docker exec <container> backup`
#
# Runs as root only to set up /config; PostgreSQL runs as PUID:PGID (so /config belongs to the host user),
# the app and Caddy as the image's unprivileged `node` user. If any of the three stops, the container stops,
# and the restart policy brings everything back up together.
set -euo pipefail

PUID="${PUID:-99}"
PGID="${PGID:-100}"
CONFIG=/config
PGDATA="$CONFIG/postgres"
PG_MAJOR=17
export PUID PGID

log() { echo "[aio] $*"; }
die() { echo "[aio] ERROR: $*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "the container must start as root (it drops to PUID $PUID itself)"

# PostgreSQL runs as the `postgres` account, renumbered to PUID:PGID.
groupmod -o -g "$PGID" postgres
usermod -o -u "$PUID" -g "$PGID" postgres >/dev/null

mkdir -p "$CONFIG" "$PGDATA" /run/postgresql
chown "$PUID:$PGID" "$CONFIG" /run/postgresql
chown -R "$PUID:$PGID" "$PGDATA"
chmod 700 "$PGDATA"

# Secrets: generated once, then always read from the file. APP_SECRET given as a variable wins (for moving an
# existing install over), and is written to the file so it's kept with the data.
gen() { tr -dc 'A-Za-z0-9' </dev/urandom | head -c 48; }
umask 077
if [ ! -s "$CONFIG/secrets.env" ]; then
  log "first start: generating $CONFIG/secrets.env (back this file up)"
  printf 'POSTGRES_PASSWORD=%s\nAPP_SECRET=%s\n' "$(gen)" "${APP_SECRET:-$(gen)}" > "$CONFIG/secrets.env"
fi
ENV_APP_SECRET="${APP_SECRET:-}"
# shellcheck disable=SC1091
. "$CONFIG/secrets.env"
if [ -n "$ENV_APP_SECRET" ] && [ "$ENV_APP_SECRET" != "$APP_SECRET" ]; then
  log "APP_SECRET from the container settings differs from secrets.env: using the container setting and saving it"
  APP_SECRET="$ENV_APP_SECRET"
  sed -i "s/^APP_SECRET=.*/APP_SECRET=$APP_SECRET/" "$CONFIG/secrets.env"
fi
[ -n "${POSTGRES_PASSWORD:-}" ] && [ -n "${APP_SECRET:-}" ] || die "$CONFIG/secrets.env must set POSTGRES_PASSWORD and APP_SECRET"
chown "$PUID:$PGID" "$CONFIG/secrets.env"
chmod 600 "$CONFIG/secrets.env"
umask 022

as_pg() { setpriv --reuid="$PUID" --regid="$PGID" --clear-groups env -i PATH="$PATH" HOME="$PGDATA" "$@"; }
as_app() { setpriv --reuid=node --regid=node --init-groups "$@"; }

# Database: created on first start, refused when it was made by another PostgreSQL major version.
if [ ! -s "$PGDATA/PG_VERSION" ]; then
  log "first start: creating the database in $PGDATA"
  pwfile="$(mktemp)"
  printf '%s\n' "$POSTGRES_PASSWORD" > "$pwfile"
  chown "$PUID" "$pwfile"
  as_pg initdb -D "$PGDATA" -U tvtender --pwfile="$pwfile" -E UTF8 --locale=C.UTF-8 --auth=scram-sha-256 >/dev/null
  rm -f "$pwfile"
fi
have="$(cat "$PGDATA/PG_VERSION")"
[ "$have" = "$PG_MAJOR" ] || die "the database in $PGDATA is PostgreSQL $have, this image has $PG_MAJOR. Restore a backup into a fresh /config instead."

PIDS=()
stopping=0
shutdown() {
  stopping=1
  log "stopping"
  [ -n "${CADDY_PID:-}" ] && kill -TERM "$CADDY_PID" 2>/dev/null || true
  [ -n "${APP_PID:-}" ] && kill -TERM "$APP_PID" 2>/dev/null || true
  [ -n "${APP_PID:-}" ] && wait "$APP_PID" 2>/dev/null || true
  [ -n "${CADDY_PID:-}" ] && wait "$CADDY_PID" 2>/dev/null || true
  # SIGINT = PostgreSQL's fast shutdown: ends sessions, writes a checkpoint, exits cleanly.
  [ -n "${PG_PID:-}" ] && kill -INT "$PG_PID" 2>/dev/null || true
  [ -n "${PG_PID:-}" ] && wait "$PG_PID" 2>/dev/null || true
  log "stopped"
}
trap 'shutdown; exit 0' TERM INT

log "starting PostgreSQL $PG_MAJOR"
as_pg postgres -D "$PGDATA" \
  -c listen_addresses=127.0.0.1 -c unix_socket_directories=/run/postgresql \
  -c shared_buffers=64MB -c work_mem=8MB -c maintenance_work_mem=64MB -c max_connections=30 &
PG_PID=$!
PIDS+=("$PG_PID")

for _ in $(seq 1 120); do
  pg_isready -q -h 127.0.0.1 -U tvtender && break
  kill -0 "$PG_PID" 2>/dev/null || die "PostgreSQL did not start (see the lines above)"
  sleep 0.5
done
pg_isready -q -h 127.0.0.1 -U tvtender || die "PostgreSQL is not ready after 60 s"

export PGPASSWORD="$POSTGRES_PASSWORD"
if [ "$(psql -h 127.0.0.1 -U tvtender -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = 'tvtender'")" != 1 ]; then
  log "creating database tvtender"
  createdb -h 127.0.0.1 -U tvtender tvtender
fi
unset PGPASSWORD

# The app sees only what it needs: its own settings from the container, the database URL and APP_SECRET.
export DATABASE_URL="postgresql://tvtender:${POSTGRES_PASSWORD}@127.0.0.1:5432/tvtender?schema=public"
export APP_SECRET
unset POSTGRES_PASSWORD
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=320}"
export MALLOC_ARENA_MAX="${MALLOC_ARENA_MAX:-2}"
export HOSTNAME=127.0.0.1 PORT=3000
export HOME=/home/node XDG_DATA_HOME=/tmp/caddy XDG_CONFIG_HOME=/tmp/caddy

cd /app
log "applying database migrations"
as_app prisma migrate deploy --schema ./prisma/schema.prisma || { shutdown; die "database migrations failed"; }
as_app node ./scripts/bootstrap.mjs || { shutdown; die "bootstrap failed"; }

log "starting the app"
as_app node server.js &
APP_PID=$!
PIDS+=("$APP_PID")

log "starting Caddy on :3100"
as_app caddy run --config /etc/caddy/Caddyfile --adapter caddyfile &
CADDY_PID=$!
PIDS+=("$CADDY_PID")

# Whichever of the three ends first, end the rest and leave with an error, so the container restarts.
set +e
wait -n "${PIDS[@]}"
code=$?
[ "$stopping" = 1 ] && exit 0
log "a process stopped unexpectedly (exit $code), stopping the container"
shutdown
exit 1
