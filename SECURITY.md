# Security

## Reporting a problem

Please **don't** report a security problem publicly. Report it privately on GitHub instead: this repository's
**Security** tab → **Report a vulnerability**. Only the maintainer can see it.

Tivio Live is built on [TV Tender](https://github.com/tvtender/tvtender). If the problem is in TV Tender's own
code (it also happens there), please report it to TV Tender too, the same way, so it gets fixed for everyone:
[report to TV Tender](https://github.com/tvtender/tvtender/security/advisories/new).

Include what you found, how to reproduce it, and which version you run (Admin → Settings → About this
server shows it). Don't include real provider addresses, playlist links or logins; made-up ones show the
problem just as well.

## Supported versions

Only the latest image (`ghcr.io/arrgh106/tiviotvtender-aio:latest`) gets security fixes. Updating is pulling
the new image and recreating the container (see the README).

## What's in scope

Anything that lets someone who isn't an admin read or change what they shouldn't: signing in without the
password, a player login reaching another person's channels, reading stored provider logins, getting around
the rate limits, cross-site scripting or request forgery in the admin site, and in this image: reaching the
app or the database past the built-in Caddy, or reading `/config/secrets.env` without root.

Out of scope: problems that need an admin account already (admins are trusted with everything), problems in
providers' own servers, and plain-http setups being readable on the network (use HTTPS for anything that
leaves your home).
