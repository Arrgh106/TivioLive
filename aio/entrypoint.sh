#!/bin/bash
# TV Tender all-in-one: starts PostgreSQL, the app and Caddy in one container and stops them in order.
#
#   /config/secrets.env   POSTGRES_PASSWORD and APP_SECRET, generated on first start. BACK IT UP: provider
#                         logins in the database can't be read without APP_SECRET.
#   /config/postgres      the database (PostgreSQL 17)
#   /config/backups       dumps written by `docker exec <container> backup`
#
# Runs as root only to set up /config; PostgreSQL runs as PUID:PGID and owns only /config/postgres, the app
# and Caddy run as the image's unprivileged `node` user. If any of the three stops, the container stops,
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

# PostgreSQL runs as the `postgres` account, renumbered to PUID:PGID. It owns /config/postgres and nothing
# else: /config itself, secrets.env and backups/ belong to root, so the database process can't touch what root
# reads at the next start.
groupmod -o -g "$PGID" postgres
usermod -o -u "$PUID" -g "$PGID" postgres >/dev/null

install -d -o root -g root -m 755 "$CONFIG"
install -d -m 700 "$PGDATA"
chown -R "$PUID:$PGID" "$PGDATA"
install -d -o "$PUID" -g "$PGID" -m 775 /run/postgresql

# Secrets: generated once, then read from the file (strictly, never run as code). APP_SECRET given as a
# variable wins (for moving an existing install over) and is saved to the file so it's kept with the data.
. /usr/local/lib/tvtender-aio/secrets.sh
gen() { local s; s="$(head -c 512 /dev/urandom | tr -dc 'A-Za-z0-9')"; printf '%s' "${s:0:48}"; }
if [ -n "${APP_SECRET:-}" ] && ! [[ "$APP_SECRET" =~ ^[A-Za-z0-9]{16,}$ ]]; then
  die "APP_SECRET must be at least 16 letters or digits"
fi
ENV_APP_SECRET="${APP_SECRET:-}"
POSTGRES_PASSWORD="" APP_DB_PASSWORD="" APP_SECRET=""
umask 077
if [ -e "$SECRETS_FILE" ]; then
  chown root:root "$SECRETS_FILE"
  chmod 600 "$SECRETS_FILE"
  read_secrets
else
  log "first start: generating $SECRETS_FILE (back this file up)"
fi
changed=0
[ -n "$POSTGRES_PASSWORD" ] || { POSTGRES_PASSWORD="$(gen)"; changed=1; }
[ -n "$APP_DB_PASSWORD" ] || { APP_DB_PASSWORD="$(gen)"; changed=1; }
if [ -n "$ENV_APP_SECRET" ] && [ "$ENV_APP_SECRET" != "$APP_SECRET" ]; then
  [ -z "$APP_SECRET" ] || log "APP_SECRET from the container settings differs from secrets.env: using the container setting and saving it"
  APP_SECRET="$ENV_APP_SECRET"; changed=1
fi
[ -n "$APP_SECRET" ] || { APP_SECRET="$(gen)"; changed=1; }
if [ "$changed" = 1 ]; then
  printf 'POSTGRES_PASSWORD=%s\nAPP_DB_PASSWORD=%s\nAPP_SECRET=%s\n' "$POSTGRES_PASSWORD" "$APP_DB_PASSWORD" "$APP_SECRET" > "$SECRETS_FILE.tmp"
  mv "$SECRETS_FILE.tmp" "$SECRETS_FILE"
fi
umask 022
install -d -o root -g root -m 700 "$CONFIG/backups"

# Run as the database user / the app user. The bg_* variants start a background job that execs straight into
# the program, so $! is the program itself and signals from shutdown() reach it (a backgrounded function would
# leave a bash subshell in between).
as_pg() { setpriv --reuid="$PUID" --regid="$PGID" --clear-groups env -i PATH="$PATH" HOME="$PGDATA" LANG=C.UTF-8 "$@"; }
as_app() { setpriv --reuid=node --regid=node --init-groups "$@"; }
bg_pg() { ( exec setpriv --reuid="$PUID" --regid="$PGID" --clear-groups env -i PATH="$PATH" HOME="$PGDATA" LANG=C.UTF-8 "$@" ) & }
bg_app() { ( exec setpriv --reuid=node --regid=node --init-groups "$@" ) & }

# Database: created on first start, refused when it was made by another PostgreSQL major version. The
# superuser `postgres` is only used here; the app connects as `tvtender`, which owns its database and nothing
# more (no superuser: no COPY … PROGRAM, no reading server files).
if [ ! -s "$PGDATA/PG_VERSION" ]; then
  # A first start that was cut short leaves a half-made directory initdb won't reuse: keep it aside.
  if [ -n "$(ls -A "$PGDATA")" ]; then
    aside="$PGDATA.incomplete-$(date +%Y%m%d-%H%M%S)"
    log "$PGDATA has no PG_VERSION (an interrupted first start?): moving it to $aside"
    mv "$PGDATA" "$aside"
    install -d -o "$PUID" -g "$PGID" -m 700 "$PGDATA"
  fi
  log "first start: creating the database in $PGDATA"
  pwfile="$(mktemp)"
  trap 'rm -f "$pwfile"' EXIT
  printf '%s\n' "$POSTGRES_PASSWORD" > "$pwfile"
  chown "$PUID" "$pwfile"
  as_pg initdb -D "$PGDATA" -U postgres --pwfile="$pwfile" -E UTF8 --locale=C.UTF-8 --auth=scram-sha-256 >/dev/null
  rm -f "$pwfile"
  trap - EXIT
fi
have="$(head -c 8 "$PGDATA/PG_VERSION")"
[ "$have" = "$PG_MAJOR" ] || die "the database in $PGDATA is PostgreSQL $have, this image has $PG_MAJOR. Restore a backup into a fresh /config instead."

# Caddy, the only listener on the network. X-Forwarded-For is believed only from TRUSTED_PROXIES (none by
# default); strict mode takes the right-most untrusted address, so a visitor can't slip in their own.
proxies="${TRUSTED_PROXIES:-}"
[[ "$proxies" =~ ^[0-9A-Fa-f.:/\ ]*$|^private_ranges$ ]] || die "TRUSTED_PROXIES: give addresses or ranges separated by spaces, or private_ranges"
install -d -o root -g root -m 755 /run/tvtender
{
  echo "{"
  echo "	admin off"
  echo "	auto_https off"
  if [ -n "${proxies// /}" ]; then
    echo "	servers {"
    echo "		trusted_proxies static $proxies"
    echo "		trusted_proxies_strict"
    echo "	}"
  fi
  echo "}"
  echo ":3100 {"
  echo "	reverse_proxy 127.0.0.1:3000 {"
  echo "		header_up X-Real-IP {client_ip}"
  echo "		header_down Location \"^http://(localhost|127\\.0\\.0\\.1):3000\" \"\""
  echo "	}"
  echo "}"
} > /run/tvtender/Caddyfile

PIDS=()
stopping=0
shutdown() {
  stopping=1
  log "stopping"
  [ -n "${NIGHTLY_PID:-}" ] && kill -TERM "$NIGHTLY_PID" 2>/dev/null || true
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
bg_pg postgres -D "$PGDATA" \
  -c listen_addresses=127.0.0.1 -c unix_socket_directories=/run/postgresql \
  -c shared_buffers=64MB -c work_mem=8MB -c maintenance_work_mem=64MB -c max_connections=30
PG_PID=$!
PIDS+=("$PG_PID")

for _ in $(seq 1 120); do
  pg_isready -q -h 127.0.0.1 -U postgres && break
  kill -0 "$PG_PID" 2>/dev/null || die "PostgreSQL did not start (see the lines above)"
  sleep 0.5
done
pg_isready -q -h 127.0.0.1 -U postgres || die "PostgreSQL is not ready after 60 s"

# The app's role and database, and its password from secrets.env (set again on every start).
PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U postgres -d postgres -v ON_ERROR_STOP=1 -q \
  -v pw="$APP_DB_PASSWORD" <<'SQL' || { shutdown; die "could not set up the database role"; }
SELECT 'CREATE ROLE tvtender LOGIN' WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'tvtender')\gexec
ALTER ROLE tvtender NOSUPERUSER NOCREATEDB NOCREATEROLE LOGIN PASSWORD :'pw';
SELECT 'CREATE DATABASE tvtender OWNER tvtender' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'tvtender')\gexec
SQL

# The app sees only what it needs: its own settings from the container, the database URL and APP_SECRET.
export DATABASE_URL="postgresql://tvtender:${APP_DB_PASSWORD}@127.0.0.1:5432/tvtender?schema=public"
export APP_SECRET
unset POSTGRES_PASSWORD APP_DB_PASSWORD TRUSTED_PROXIES
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=320}"
export MALLOC_ARENA_MAX="${MALLOC_ARENA_MAX:-2}"
# Loopback only, so nothing reaches the app past Caddy (which sets X-Real-IP). Next.js then builds redirects
# from this address (http://localhost:3000/login); Caddy turns those back into relative ones.
export HOSTNAME=127.0.0.1 PORT=3000
export HOME=/home/node

cd /app
log "applying database migrations"
as_app prisma migrate deploy --schema ./prisma/schema.prisma || { shutdown; die "database migrations failed"; }
as_app node ./scripts/bootstrap.mjs || { shutdown; die "bootstrap failed"; }

log "starting the app"
bg_app node server.js
APP_PID=$!
PIDS+=("$APP_PID")

log "starting Caddy on :3100"
# Caddy faces the network: it gets a clean environment, without APP_SECRET or the database URL.
bg_app env -i PATH="$PATH" HOME=/tmp/caddy XDG_DATA_HOME=/tmp/caddy XDG_CONFIG_HOME=/tmp/caddy \
  caddy run --config /run/tvtender/Caddyfile --adapter caddyfile
CADDY_PID=$!
PIDS+=("$CADDY_PID")

# Nightly database backups (not in PIDS: a failed backup must not stop the container). They run as root, so with a
# clean environment: not the app's HOME (writable by the app user), APP_SECRET or DATABASE_URL.
( exec env -i PATH="$PATH" HOME=/root LANG=C.UTF-8 TZ="${TZ:-}" KEEP="${KEEP:-14}" /usr/local/bin/backup --nightly ) &
NIGHTLY_PID=$!

# Whichever of the three ends first, end the rest and leave with an error, so the container restarts.
set +e
wait -n "${PIDS[@]}"
code=$?
[ "$stopping" = 1 ] && exit 0
log "a process stopped unexpectedly (exit $code), stopping the container"
shutdown
exit 1
