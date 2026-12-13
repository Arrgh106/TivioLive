# Tivio Live all-in-one container

Tivio Live is part of Tivio and based on TV Tender. This image runs the Tivio Live app as a single container.

The usual install runs TV Tender as several containers (app, PostgreSQL, Caddy, applier) with Docker Compose.
Hosts that manage single containers, such as Unraid, can run this image instead: app, PostgreSQL 17 and Caddy
in one container, everything that must be kept under `/config`.

```sh
docker run -d --name tvtender --restart unless-stopped -p 3100:3100 \
  -v /path/to/tvtender:/config -e TZ=Europe/Berlin ghcr.io/arrgh106/tiviotvtender-aio:latest
docker logs tvtender | grep "Setup code"     # then open http://<server>:3100/setup
```

On Unraid use the template [unraid/tvtender-aio.xml](../unraid/tvtender-aio.xml).

## /config

| Path | What |
| --- | --- |
| `secrets.env` | database passwords and `APP_SECRET`, generated on first start, root-only. **Back it up separately**: provider logins in the database can't be read without `APP_SECRET`. |
| `postgres/` | the database. Owned by `PUID`:`PGID` (default 99:100); everything else in `/config` belongs to root. |
| `backups/` | dumps from `docker exec tvtender backup` (newest 14 kept). |

## Settings

The variables from the main README work the same (`PUBLIC_URL`, `PLAYER_HTTP_URL`, `TZ`, `GUIDE_DAYS`,
`LOGO_LIBRARY`, `XTREAM_USER_AGENT`, `TURNSTILE_*`). Specific to this image:

| Variable | Default | Purpose |
| --- | --- | --- |
| `PUID`, `PGID` | `99`, `100` | owner of `/config/postgres` (the database process) |
| `TRUSTED_PROXIES` | – (none) | your reverse proxy's addresses or ranges, separated by spaces; only these may tell the visitor's address with `X-Forwarded-For` |
| `APP_SECRET` | – | only to bring over an existing install's secret; otherwise generated |

There is no applier, so **Admin → Settings → Network can't switch setups** here. For TVs in other homes, put
your own reverse proxy (Nginx Proxy Manager, …) with HTTPS in front of port 3100 and set `PUBLIC_URL`. Sign-in
rate limits use the visitor's address: the built-in Caddy takes it from `X-Forwarded-For` when the request
comes from `TRUSTED_PROXIES` (the Unraid template sets `172.17.0.0/16`, the Docker bridge network NPM forwards from). Keep the proxy's access log free of player URLs (they carry logins).

## Backup and restore

```sh
docker exec tvtender backup                                   # writes /config/backups/tvtender-….dump
```

Restore (with the same `secrets.env` in place):

```sh
docker exec tvtender bash -c '. /usr/local/lib/tvtender-aio/secrets.sh; read_secrets; export PGPASSWORD=$POSTGRES_PASSWORD
  dropdb -h 127.0.0.1 -U postgres --force tvtender && createdb -h 127.0.0.1 -U postgres -O tvtender tvtender &&
  PGPASSWORD=$APP_DB_PASSWORD
  pg_restore -h 127.0.0.1 -U tvtender -d tvtender --no-owner /config/backups/tvtender-YYYYMMDD-HHMMSS.dump'
docker restart tvtender                                       # then Admin → EPG → Refresh now
```

A backup from the Compose install restores the same way; copy its `APP_SECRET` into `secrets.env` (or the
`APP_SECRET` variable) first.

## Updates

Pull the new image and recreate the container; migrations run on start. The image stays on PostgreSQL 17. A
database made by another major version is refused at start: restore a backup into an empty `/config` instead.
