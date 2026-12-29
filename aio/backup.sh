#!/bin/bash
# Database backups inside the all-in-one container.
#   docker exec tiviolive backup       one backup now
#   backup --nightly                   started by the entrypoint: one every night after 03:15 (container time
#                                      zone, TZ); if the container was off then, one soon after it starts
# Writes /config/backups/tvtender-YYYYMMDD-HHMMSS.dump and keeps the newest $KEEP (default 14). Each result is
# recorded in the app (Settings → About, and the "no recent backup" alert), like upstream's install/backup.sh.
# Guide programmes are left out: the next guide refresh rebuilds them. Provider logins in the dump are
# encrypted with APP_SECRET (/config/secrets.env): keep a copy of that file separately.
# Restore: see aio/README.md.
set -euo pipefail
# Runs as root: never read startup files from a home the app user can write to.
export HOME=/root
unset PSQLRC
. /usr/local/lib/tvtender-aio/secrets.sh
read_secrets
KEEP="${KEEP:-14}"
AT=195 # minutes after midnight: 3:15
dir=/config/backups

record() { # tells the app how it went; never fails a backup
  PGPASSWORD="$APP_DB_PASSWORD" psql -X -h 127.0.0.1 -U tvtender -d tvtender -q -c "$1" > /dev/null 2>&1 || true
}

backup() {
  install -d -o root -g root -m 700 "$dir"
  local f
  f="$dir/tvtender-$(date +%Y%m%d-%H%M%S).dump"
  umask 077
  if ! PGPASSWORD="$APP_DB_PASSWORD" pg_dump -h 127.0.0.1 -U tvtender -d tvtender -Fc \
      --exclude-table-data='"Program"' --exclude-table-data='"EpgChannel"' > "$f.tmp" || [ ! -s "$f.tmp" ]; then
    echo "$(date -Is) backup FAILED" >&2
    rm -f "$f.tmp"
    record "UPDATE \"BackupStatus\" SET \"failedAt\" = now() AT TIME ZONE 'utc'"
    return 1
  fi
  mv "$f.tmp" "$f"
  ls -1t "$dir"/tvtender-*.dump | tail -n +$((KEEP + 1)) | while read -r old; do rm -f -- "$old"; done
  record "UPDATE \"BackupStatus\" SET \"okAt\" = now() AT TIME ZONE 'utc', \"okBytes\" = $(wc -c < "$f"), \"failedAt\" = NULL"
  echo "$(date -Is) backup OK: $f ($(du -h "$f" | cut -f1))"
}

# due: true when there's no dump from after the last 03:15.
due() {
  local h m since
  h=$((10#$(date +%H))); m=$((10#$(date +%M)))
  since=$((h * 60 + m - AT))
  [ "$since" -ge 0 ] || since=$((since + 1440))
  [ -z "$(find "$dir" -maxdepth 1 -name 'tvtender-*.dump' -mmin "-$((since + 1))" 2>/dev/null)" ]
}

case "${1:-}" in
  "") backup ;;
  --nightly)
    trap 'exit 0' TERM INT
    echo "$(date -Is) nightly backups on: after 03:15, the newest $KEEP kept"
    while :; do
      # Waits first: right after a start the app is still migrating the database.
      sleep 600 & wait $!
      if due; then backup || true; fi # a failed one is tried again in 10 minutes
    done ;;
  *) echo "Unknown option: $1" >&2; exit 2 ;;
esac
