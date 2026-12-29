# TV Tender all-in-one container (Tivio fork)

This fork keeps TV Tender as it is upstream and adds only this image: TV Tender as a single container, for Unraid
(container `tiviolive`) and similar hosts. Later its functions move into Tivio.

TV Tender's own install runs several containers (app, PostgreSQL, Caddy, applier) with Docker Compose. This fork
ships only this image, for hosts that manage single containers such as Unraid: app, PostgreSQL 17 and Caddy
in one container, everything that must be kept under `/config`.

```sh
docker run -d --name tiviolive --restart unless-stopped -p 3100:3100 \
  -v /path/to/tiviolive:/config -e TZ=Europe/Berlin ghcr.io/arrgh106/tiviotvtender-aio:latest
docker logs tiviolive | grep "Setup code"     # then open http://<server>:3100/setup
```

On Unraid use the template [unraid/tiviolive.xml](../unraid/tiviolive.xml).

## /config

| Path | What |
| --- | --- |
| `secrets.env` | database passwords and `APP_SECRET`, generated on first start, root-only. **Back it up separately**: provider logins in the database can't be read without `APP_SECRET`. |
| `postgres/` | the database. Owned by `PUID`:`PGID` (default 99:100); everything else in `/config` belongs to root. |
| `backups/` | database dumps: one every night after 03:15 (container time zone) and any from `docker exec tiviolive backup`; newest 14 kept. |

## Settings

All variables are listed in the main README's [Configuration](../README.md#configuration). Specific to this
image:

| Variable | Default | Purpose |
| --- | --- | --- |
| `PUID`, `PGID` | `99`, `100` | owner of `/config/postgres` (the database process) |
| `TRUSTED_PROXIES` | – (none) | your reverse proxy's addresses or ranges, separated by spaces; only these may tell the visitor's address with `X-Forwarded-For` |
| `APP_SECRET` | – | only to bring over an existing install's secret; otherwise generated |

There is no applier, so **Admin → Settings → Network can't switch setups** here. For TVs in other homes, put
your own reverse proxy (Nginx Proxy Manager, …) with HTTPS in front of port 3100 and set `PUBLIC_URL`. Sign-in
rate limits use the visitor's address: the built-in Caddy takes it from `X-Forwarded-For` when the request
comes from `TRUSTED_PROXIES` (the Unraid template sets `172.17.0.0/16`, the Docker bridge network NPM forwards from). Keep the proxy's access log free of player URLs and the TV setup links `/tv/…` (both are as good as a login).

## Backup and restore

The container makes a backup every night after 03:15 (or soon after it starts, if it was off then) and records
it in the app (Settings → About; an alert comes up when there has been none for a while). One now:

```sh
docker exec tiviolive backup                                   # writes /config/backups/tvtender-….dump
```

Restore (with the same `secrets.env` in place):

```sh
docker exec tiviolive bash -c '. /usr/local/lib/tvtender-aio/secrets.sh; read_secrets; export PGPASSWORD=$POSTGRES_PASSWORD
  dropdb -h 127.0.0.1 -U postgres --force tvtender && createdb -h 127.0.0.1 -U postgres -O tvtender tvtender &&
  PGPASSWORD=$APP_DB_PASSWORD
  pg_restore -h 127.0.0.1 -U tvtender -d tvtender --no-owner /config/backups/tvtender-YYYYMMDD-HHMMSS.dump'
docker restart tiviolive                                      # then Admin → Guide → Refresh now
```

A backup from a TV Tender Compose install restores the same way; copy its `APP_SECRET` into `secrets.env` (or the
`APP_SECRET` variable) first.

## Locked out

```sh
docker exec -it tiviolive reset-password                       # lists the accounts that can sign in
docker exec -it tiviolive reset-password you@example.com       # prints a new password, signs it out everywhere
```

## Commands in the app that are for TV Tender's Compose install

Some pages show commands for TV Tender's own install. In this container use these instead:

| The app says | Here |
| --- | --- |
| run the installer again / `curl … install.sh \| sh` (update) | **don't**: it would set up a second install. Update the image (below) |
| `docker compose logs app` | `docker logs tiviolive` |
| `docker compose restart app` | `docker restart tiviolive` |

## Updates

Pull the new image and recreate the container (on Unraid: Docker → Check for Updates, then apply update);
migrations run on start. The image stays on PostgreSQL 17. A
database made by another major version is refused at start: restore a backup into an empty `/config` instead.
