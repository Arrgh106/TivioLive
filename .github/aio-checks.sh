#!/bin/bash
# Checks run inside the all-in-one container by .github/workflows/aio.yml:  docker exec -i t bash < this file
set -euo pipefail
fail() { echo "FAIL: $*" >&2; exit 1; }

# The app's database role is not a superuser.
. /usr/local/lib/tvtender-aio/secrets.sh
read_secrets
su=$(PGPASSWORD="$APP_DB_PASSWORD" psql -h 127.0.0.1 -U tvtender -d tvtender -tAc \
  "SELECT rolsuper FROM pg_roles WHERE rolname = current_user")
[ "$su" = f ] || fail "app role is a superuser"

# Caddy got TRUSTED_PROXIES.
grep -q "trusted_proxies static 172.17.0.0/16" /run/tvtender/Caddyfile || fail "trusted_proxies missing"

# postgres, node and caddy are direct children of the entrypoint, so its signals reach them.
declare -A comm ppid
for d in /proc/[0-9]*; do
  p=${d#/proc/}
  [ -r "$d/stat" ] || continue
  comm[$p]=$(cat "$d/comm" 2>/dev/null) || continue
  ppid[$p]=$(sed 's/.*) //' "$d/stat" | cut -d' ' -f2)
done
ep=""
for p in "${!comm[@]}"; do if [ "${comm[$p]}" = tvtender-aio ]; then ep=$p; fi; done
[ -n "$ep" ] || fail "entrypoint not found"
for c in postgres node caddy; do
  found=""
  for p in "${!comm[@]}"; do
    # Next.js renames its process to "next-server (v…)".
    case "$c:${comm[$p]}" in "$c:$c" | node:next-server*) if [ "${ppid[$p]}" = "$ep" ]; then found=$p; fi ;; esac
  done
  [ -n "$found" ] || fail "$c is not a direct child of the entrypoint"
  if [ "$c" = caddy ]; then caddy_pid=$found; fi
done

# Caddy's environment holds no secrets.
if tr '\0' '\n' < "/proc/$caddy_pid/environ" | grep -qE '^(APP_SECRET|DATABASE_URL|POSTGRES_PASSWORD|APP_DB_PASSWORD)='; then
  fail "secrets in Caddy's environment"
fi
echo "aio checks OK"
