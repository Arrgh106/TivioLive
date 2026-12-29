#!/bin/bash
# Sets a new password for an account, when nobody can sign in any more:
#   docker exec -it tiviolive reset-password [email]
# Runs upstream's scripts/reset-password.mjs as the app user, with the database URL from secrets.env.
set -euo pipefail
. /usr/local/lib/tvtender-aio/secrets.sh
read_secrets
export DATABASE_URL="postgresql://tvtender:${APP_DB_PASSWORD}@127.0.0.1:5432/tvtender?schema=public"
unset POSTGRES_PASSWORD APP_DB_PASSWORD APP_SECRET
cd /app
exec setpriv --reuid=node --regid=node --init-groups env HOME=/home/node node scripts/reset-password.mjs "$@"
