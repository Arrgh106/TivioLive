#!/bin/bash
# Database backup inside the all-in-one container:  docker exec tiviolive backup
# Writes /config/backups/tvtender-YYYYMMDD-HHMMSS.dump and keeps the newest $KEEP (default 14).
# Guide programmes are left out: the next guide refresh rebuilds them. Provider logins in the dump are
# encrypted with APP_SECRET (/config/secrets.env): keep a copy of that file separately.
# Restore: see aio/README.md.
set -euo pipefail
. /usr/local/lib/tvtender-aio/secrets.sh
read_secrets
KEEP="${KEEP:-14}"
dir=/config/backups
install -d -o root -g root -m 700 "$dir"
f="$dir/tvtender-$(date +%Y%m%d-%H%M%S).dump"
umask 077
PGPASSWORD="$APP_DB_PASSWORD" pg_dump -h 127.0.0.1 -U tvtender -d tvtender -Fc \
  --exclude-table-data='"Program"' --exclude-table-data='"EpgChannel"' > "$f.tmp"
if [ ! -s "$f.tmp" ]; then
  echo "$(date -Is) backup FAILED: empty dump" >&2
  rm -f "$f.tmp"
  exit 1
fi
mv "$f.tmp" "$f"
ls -1t "$dir"/tvtender-*.dump | tail -n +$((KEEP + 1)) | while read -r old; do rm -f -- "$old"; done
echo "$(date -Is) backup OK: $f ($(du -h "$f" | cut -f1))"
