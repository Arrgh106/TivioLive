<h1><picture><source media="(prefers-color-scheme: dark)" srcset="brand/tivio-live-logo-dark.svg"><img src="brand/tivio-live-logo-light.svg" alt="Tivio Live" height="44"></picture></h1>

**Tivio Live** is the live-TV building block of Tivio: one place to look after other people's TVs. It manages
the IPTV subscriptions you already pay for: add each person's Xtream Codes or M3U subscription once, pick the
categories they actually watch, fix up the TV guide, and give every TV its own login for TiviMate, IPTV
Smarters or any other Xtream Codes player. When something changes, you change it on your server, and nobody
has to touch their TV.

**Video never goes through your server.** Players ask Tivio Live for the channel list and guide; when they start
a channel they get a redirect and stream straight from the provider.

Tivio Live is based on [TV Tender](https://github.com/tvtender/tvtender) and follows its releases. It adds
Tivio's look (light and dark theme, Tivio navigation) and ships as a single container for Unraid and similar
hosts. Connecting it to the rest of Tivio comes later.

<picture><source media="(prefers-color-scheme: dark)" srcset="site/img/tivio-live-home-dark.png"><img src="site/img/tivio-live-home-light.png" alt="Admin home: everyone's TVs at a glance"></picture>

> [!IMPORTANT]
> **Tivio Live does not host, provide, sell or link to any IPTV service, channels, streams or content.**
> It's management software only: it organises subscriptions you already have from a provider of your choice.
> The project has no affiliation with any provider and includes no playlists, server addresses or logins.
> You're responsible for making sure your subscriptions and how you use them are legal where you live and
> allowed by your provider's terms. See [Disclaimer](#disclaimer).

## Install

Tivio Live runs as **one container**: the app, PostgreSQL 17 and Caddy together, with everything that must be
kept under `/config`. The image is `ghcr.io/arrgh106/tiviotvtender-aio:latest` (amd64).

**Unraid:** add the template [unraid/tiviolive.xml](unraid/tiviolive.xml) (container name `tiviolive`,
port 3100, `/config` → `/mnt/cache/appdata/tiviolive`), check the time zone and apply.

**Any other Docker host:**

```sh
docker run -d --name tiviolive --restart unless-stopped -p 3100:3100 \
  -v /path/to/tiviolive:/config -e TZ=Europe/Berlin ghcr.io/arrgh106/tiviotvtender-aio:latest
```

On first start the container prints a one-time setup code:

```sh
docker logs tiviolive | grep "Setup code"
```

Open `http://<server>:3100/setup`, enter the code with your email and a password, and you're the admin.

> [!IMPORTANT]
> **Back up `/config/secrets.env`** (a password manager is ideal). It is generated on first start and holds
> `APP_SECRET`, which encrypts the provider logins in the database: a backup restored without it can't read
> them, and every playlist would have to be added again.

TVs in the same house use `http://<server>:3100` as the server address. For TVs in other homes, put your own
reverse proxy with HTTPS in front of port 3100 (Nginx Proxy Manager, Caddy, Traefik…), set **Public URL**
(`PUBLIC_URL`) to its address, and add the proxy's network to **Trusted proxies** (`TRUSTED_PROXIES`) so
sign-in rate limits see the visitor's real address. Keep the proxy's access log free of player URLs: they carry
logins. Admin → Settings → Network, which switches setups in TV Tender's Compose install, can't switch setups in
this container.

Details on `/config`, ownership and restoring: [aio/README.md](aio/README.md).

## First steps in the app

1. **Admin → People**, **+ Add a person**: add the people who will watch. "Managed" people need only a name
   and never use the website; you run everything for them.
2. **Admin → Playlists**, **+ Add playlist**: choose **Xtream Codes** or **M3U playlist** and who it
   **Belongs to**. The login is tested and the first channel sync starts (large providers take a minute or two).
   - An M3U link of the form `get.php?username=…&password=…` is added as Xtream Codes when that login works,
     which also gives catch-up and the provider's guide.
   - Some providers block M3U downloads (an error such as HTTP 884): add those as Xtream Codes.
3. On the playlist's **Categories** tab, choose categories and hide everything they don't watch.
4. **Admin → EPG**: add free guide feeds from the presets if the provider's guide is incomplete. After the
   refresh, the playlist's **Guide** tab lists channels still without a guide.
5. Back in the person's card, **+ New player** for each TV. In the TV app choose **Xtream Codes**
   (Smarters: "Login with Xtream Codes API") and enter the server address, username and password shown.

The provider's connection limit still applies across every player using that playlist.

## Updating

Tivio Live follows TV Tender: a new TV Tender release is merged here and published as a new image. Admin →
Settings → Updates shows when TV Tender has a new version; Tivio Live gets it with its next release.

To update, pull the new image and recreate the container (on Unraid: Docker → **Check for Updates**, then
**apply update**). Database changes are applied on start, and `/config` is kept. The image stays on
PostgreSQL 17.

## Backups

```sh
docker exec tiviolive backup
```

writes a compressed database dump to `/config/backups/` and keeps the newest 14 (a few MB each; guide
programmes are left out because the next refresh rebuilds them). Run it nightly (on Unraid with the User
Scripts plugin), and copy the backups and `secrets.env` to another machine too. Restoring is described in
[aio/README.md](aio/README.md#backup-and-restore).

## Other homes and special players

### Plain-http player address

Streams are redirects to the provider, and most providers only have `http://` servers. Some Android apps
(those using the stock ExoPlayer, e.g. many "IPTV Player" apps) refuse to follow a redirect from an https
server to an http provider: they log in and list channels, then every channel fails. TiviMate, IPTV Smarters,
VLC and mpv-based players follow it fine. On the home-network setup everything is http already.

For the others, behind HTTPS, give players a second, plain-http address. This needs your own reverse proxy:

1. Add a DNS record for it (e.g. `tvp.example.com`) pointing at the same server.
2. On your reverse proxy, add a plain-http site for it that forwards only the player paths to port 3100 and
   sends everything else to the https site, so the website and sign-in never run over http. With Caddy:

   ```
   http://tvp.example.com {
   	@player path /player_api.php /get.php /xmltv.php /live/* /timeshift/* /movie/* /series/*
   	handle @player {
   		reverse_proxy <server>:3100
   	}
   	handle {
   		redir https://tv.example.com{uri}
   	}
   }
   ```

   Add the proxy's address to `TRUSTED_PROXIES` so rate limits see the TV's address.
3. Set **Plain-http player URL** (`PLAYER_HTTP_URL=http://tvp.example.com`) in the container settings and
   apply. Players that log in on that address get http links throughout.
4. Behind Cloudflare: "Always Use HTTPS" applies to the whole zone, so switch it off and add a Redirect Rule
   instead: when `(not ssl) and http.host ne "tvp.example.com"`, redirect to
   `concat("https://", http.host, http.request.uri.path)` (301, keep the query string).

The TV login's password travels unencrypted on that address. The provider's own login already does, in
every stream redirect to an http provider, so this adds little; use it only for apps that need it.

## Configuration

Set in the container settings (on Unraid: edit the container), then apply.

| Variable | Default | Purpose |
| --- | --- | --- |
| `TZ` | `UTC` (template: `Europe/Berlin`) | server time zone |
| `PUBLIC_URL` | address you opened | address handed to TV apps, e.g. `https://tv.example.com` |
| `PLAYER_HTTP_URL` | – | optional plain-http address for TV apps (see above) |
| `TRUSTED_PROXIES` | – (template: `172.17.0.0/16`) | your reverse proxy's addresses or ranges, separated by spaces; only these may tell the visitor's address with `X-Forwarded-For` |
| `GUIDE_DAYS` | `3` | days of guide kept, 1–14 (default only; Admin → Settings wins) |
| `LOGO_LIBRARY` | `on` | fallback logos from the tv-logos library (default only; Admin → Settings wins) |
| `XTREAM_USER_AGENT` | `okhttp/4.12.0` | User-Agent sent to providers |
| `TURNSTILE_SITE_KEY`, `TURNSTILE_SECRET_KEY` | – | optional [Cloudflare Turnstile](https://www.cloudflare.com/products/turnstile/) check on the sign-in page |
| `APP_SECRET` | generated | only to bring over an existing install's secret |
| `PUID`, `PGID` | `99`, `100` | owner of `/config/postgres` (the database process) |

## Features

- **People-first admin.** The admin works with three things: **people**, their **playlists** (subscriptions)
  and their **players** (one login per TV app). Admin → Home shows whether everyone is OK; Admin → People has a
  card per person with their playlists and players. Switch a player to another playlist from a dropdown and it
  keeps its login, so nothing changes on the TV. Several players can share one playlist.
- **Managed people** need only a name and have no website login: the admin runs their playlists and players.
  People who can sign in see their players on their Account page and can rename their own playlists.
- **Unassigned playlists.** Add a playlist without an owner, set up categories and guide first, and give it to
  someone later.
- **Test a list of playlists**: paste many M3U or Xtream links and check them all at once (login, account
  status, expiry, connections in use, channel counts). Nothing is saved unless you add one.
- **Xtream Codes playlists** with account expiry and connection limit, and catch-up where the provider supports
  it. **M3U / m3u_plus / m3u8 playlists**: groups become categories, `tvg-id`/`tvg-logo` are kept, movies and
  series are skipped, and the playlist's own guide link (`url-tvg`) is picked up automatically.
- **Backup server addresses (DNS failover).** Give one Xtream subscription several server addresses (paste the
  provider's whole DNS list). Every call to the provider tries them in turn, starting with the one that last
  worked, and TVs are always sent to the address that worked most recently. When one goes down they move to a
  backup at their next channel change. Nothing changes on the TV: it only ever knows Tivio Live's address.
- **Category picker.** Hide everything nobody watches (a 50,000-channel provider becomes a few hundred), or
  don't import it at all: its channels aren't stored, so the database stays small and syncs are faster. New
  categories can start visible, hidden or not imported.
- **Guide (EPG).** Combines the provider's guide with free public feeds (epgshare01, i.mjh.nz presets, or any
  XMLTV URL) and matches channels automatically: guide ids, names, US/Canadian call signs, local stations by
  network, number and city, and regional sports networks. A review page shows unmatched channels with
  suggestions, and you can match by hand, one by one or all at once with a preview (Match guides now). Each login gets one small XMLTV file with only its channels. A feed
  with the wrong time zone can be shifted. Event slots and 24/7 channels get a guide made from their name
  (optionally every channel without a guide does).
- **Own channel list per player**: instead of the playlist's channels, a TV can get up to 400 hand-picked
  channels in your order, numbered 1, 2, 3…, with your own categories as folders. Copy another player's list,
  or download it as an .m3u backup and load it back.
- **Player activity**: whether a TV is online or idle for days, the app and device, the last channel started,
  when it last fetched the channel list and guide, and how many devices are using a provider against its
  connection limit. Only channel starts are known (streams are redirects); history is kept 30 days.
- **Admin alerts**: a provider down for 2+ hours, the guide refresh failing, a subscription about to expire, a
  backup address failing, or a TV not connecting for days. Alerts open once and clear by themselves.
  Optionally (off by default), Tivio Live asks the provider how many streams are in use after each channel
  start: the count shows on People, and an alert names the TVs when every stream was taken.
- **Favourites that stay.** TVs see Tivio Live's own channel ids. When the provider renumbers channels, the sync
  re-links them, so favourites and channel lists on the TV keep working. When you move a TV to another
  playlist (even another provider), channels that clearly match by name keep the ids that TV already knew, so
  its favourites carry over; other TVs are not affected.
- **Fallback channel logos** from the [tv-logos](https://github.com/tv-logo/tv-logos) library or the guide
  feed's icons, and current **team logos** for single-team NFL, MLB, NBA and NHL channels. Logos are hotlinked:
  TVs load them from their source, and Tivio Live stores and serves no images.
- **Plain-language status** for each person ("working normally", "your provider is having problems, nothing to
  change on your TV", "expired") with a "Check now" button. Xtream accounts get a light check every hour (one
  API call; no stream, no connection used). Channels resync and guides refresh every 12 hours.
- **Groups of people** (Family, Friends…) to filter People and Playlists.

## How it works

```
 TiviMate / Smarters ──(Xtream login: channel list, guide)──► Tivio Live ──(sync, a few times a day)──► Provider
        │                                                        │
        └──────────── video, straight from the provider ◄── 302 redirect
```

### The Xtream protocol, in short

Most IPTV apps (TiviMate, IPTV Smarters and many others) speak **Xtream Codes**, usually just called
"Xtream". It's named after the Xtream Codes server software and is often misspelled "Xtreme". It is a simple
web protocol:

1. The app is given a **server address, a username and a password**.
2. It downloads the account details and channel list from `/player_api.php?username=…&password=…`, an M3U
   playlist from `/get.php?username=…&password=…`, and the guide from `/xmltv.php?username=…&password=…`.
3. To play a channel it opens `/live/<username>/<password>/<channel id>.ts` (catch-up:
   `/timeshift/…`).

The **username and password are part of every URL**. That is how the protocol works, not something an app or
server can opt out of. Channel ids matter too: apps store favourites and recently watched channels by them.

### What Tivio Live does with it

TVs always see Tivio Live as an Xtream server, whatever kind of playlist is behind it. Each TV gets its own
**TV login** made by Tivio Live, never the provider's. Tivio Live answers the channel list and guide itself (only
the channels you allowed, with your fixes and its own stable channel ids). For each channel the TV starts, it
checks the TV login and that this TV may watch that channel, then answers with a **redirect to the provider's
stream URL**. The video goes straight from the provider to the TV and never passes through your server.

Provider passwords, playlist URLs and stream URLs (which usually contain logins) are stored encrypted with your
`APP_SECRET`.

## How it's built and tested

Tivio Live is TV Tender's code with Tivio's branding and a single-container image on top. Changes are made with
[Claude Code](https://claude.com/claude-code) as a coding assistant (commits it helped with say so), reviewed,
and only merged when the checks below pass.

- **End-to-end browser test** ([e2e/](e2e/README.md)), run locally before merging (`cd e2e && npm test`):
  TV Tender's suite in a real Chrome against the production build, a throwaway Postgres and a fake Xtream
  provider, plus checks for the Tivio Live branding, the light and dark theme and the navigation, on desktop,
  tablet and phone sizes.
- **On pushes to `main` and every pull request** ([build.yml](.github/workflows/build.yml)): schema check, type
  check and a Docker image build.
- **Install test** ([install-test.yml](.github/workflows/install-test.yml)): runs TV Tender's installer with
  this code on pull requests that touch the install, the image, the database or the setup page.
- **All-in-one image** ([aio.yml](.github/workflows/aio.yml)): builds the container and starts it with the
  Unraid template's settings: first start, setup code, backup, restart with the data kept, clean shutdown of
  the database. Only then is the image published (from `main`).

## Security notes

- In the container only Caddy listens on the network (port 3100). The app listens on `127.0.0.1:3000` and
  PostgreSQL on `127.0.0.1`, neither is published. Caddy sets the visitor's address (`X-Real-IP`) that rate
  limits use, overwriting anything a visitor sends, and trusts `X-Forwarded-For` only from `TRUSTED_PROXIES`.
- `secrets.env` is readable by root only; the app connects to the database with its own role, not as the
  database superuser. Caddy gets no secrets.
- Exposing plain http to the internet with port forwarding sends passwords unencrypted. Put a reverse proxy
  with HTTPS in front for that.
- Sign-in is protected against password guessing: 10 attempts per IP and 20 failed attempts per email per
  15 minutes, at most 2 password checks at a time (so a flood can't slow down TVs), and optional Turnstile.
  Player logins are rate-limited per IP after failures. The first-run setup code is stored only as a hash,
  works once and is rate-limited.
- Behind Cloudflare, keep challenges (Bot Fight Mode, "I'm Under Attack", challenge rules) away from
  `/player_api.php`, `/get.php`, `/xmltv.php`, `/live/` and `/timeshift/`: TV apps can't solve them.
- Treat TV logins like passwords: anyone who has one can use that subscription. Revoke a lost device's
  login from its person's card.
- **A TV can see the provider's login.** The redirect for each channel is the provider's own stream URL, and
  Xtream URLs contain the provider's username and password. So anyone who has a TV login can find the provider
  login by looking at the redirect. This is the price of never sending video through your server. If that
  matters, change the password at the provider and update the playlist in Tivio Live.
- **Passwords in URLs end up in logs.** TV logins travel in every request URL (see "The Xtream protocol, in
  short"). The built-in Caddy keeps no access log; keep them out of your own proxy's logs too.

Found a security problem? Please report it privately: see [SECURITY.md](SECURITY.md).

## Development

Node 22+ and any Postgres; no Docker needed.

```sh
cp .env.example .env        # point DATABASE_URL at Postgres, set APP_SECRET
npm install
npx prisma migrate deploy
npm run bootstrap           # prints a setup code (or creates the admin from ADMIN_EMAIL/ADMIN_PASSWORD)
npm run dev                 # http://localhost:3100
```

Schema changes: edit `prisma/schema.prisma`, then `npm run db:migrate -- --name <change>`.
Checks: `npm run typecheck`. Stack: Next.js 15 (App Router), React 19, Prisma 6, Postgres 17.

End-to-end browser checks (no Postgres or Docker needed; everything is throwaway and local, against a fake
provider; see [e2e/README.md](e2e/README.md)):

```sh
cd e2e && npm install && npm test   # builds the app, runs the admin/user/TV-app checks in Chrome
```

See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

## Roadmap

- Connect Tivio Live to the rest of Tivio
- Follow new TV Tender releases (see TV Tender's own roadmap for what's coming there)

## Licence

[GNU AGPL-3.0](LICENSE), like TV Tender. Tivio Live is a modified version of
[TV Tender](https://github.com/tvtender/tvtender); its source, including all changes, is in this repository.
If you run a changed version for other people over a network, you must offer them its source code too.

## Disclaimer

Tivio Live is software for managing IPTV subscriptions that you obtain yourself. It does **not** host, provide,
sell, resell, recommend or link to any IPTV service, and it contains no channel lists, streams, playlists,
provider addresses or credentials. Video is streamed directly from your provider to your player; it isn't
stored, copied or relayed by Tivio Live.

The free guide (EPG) presets point to public XMLTV listings feeds that contain programme schedules only, no
video.

You alone are responsible for the subscriptions you add and for complying with copyright law, your
provider's terms and the laws where you live. The authors don't condone using this software with unlicensed
or pirated services. The software is provided "as is", without warranty of any kind, and the authors aren't
liable for how it's used.
