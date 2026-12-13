# TV Tender all-in-one: app, PostgreSQL 17 and a small Caddy proxy in one container, for hosts that manage
# single containers (Unraid and the like). Everything that must survive lives under /config.
# Build from the repository root:  docker build -f aio/Dockerfile .

FROM node:22-bookworm-slim AS base
RUN apt-get update && apt-get install -y --no-install-recommends openssl ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app

FROM base AS deps
COPY package.json package-lock.json ./
RUN npm ci

FROM base AS builder
COPY --from=deps /app/node_modules ./node_modules
COPY . .
ENV NEXT_TELEMETRY_DISABLED=1
RUN npx prisma generate && npm run build

FROM caddy:2.11-alpine AS caddy

FROM base AS runner
# PostgreSQL 17 from the PostgreSQL project's own apt repository (Debian bookworm ships 16), without the
# default cluster: the entrypoint creates ours under /config.
RUN apt-get update && apt-get install -y --no-install-recommends curl tini \
 && install -d /usr/share/postgresql-common/pgdg /etc/postgresql-common \
 && curl -fsSL -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc https://www.postgresql.org/media/keys/ACCC4CF8.asc \
 && echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt bookworm-pgdg main" > /etc/apt/sources.list.d/pgdg.list \
 && echo "create_main_cluster = false" > /etc/postgresql-common/createcluster.conf \
 && apt-get update && apt-get install -y --no-install-recommends postgresql-17 \
 && apt-get purge -y curl && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
COPY --from=caddy /usr/bin/caddy /usr/local/bin/caddy

ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PATH=/usr/lib/postgresql/17/bin:$PATH
# Prisma CLI for `migrate deploy` at startup; keep in sync with package.json.
RUN npm install -g prisma@6.19.3 && npm cache clean --force

COPY --from=builder --chown=node:node /app/.next/standalone ./
COPY --from=builder --chown=node:node /app/.next/static ./.next/static
COPY --from=builder --chown=node:node /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=builder --chown=node:node /app/node_modules/@prisma ./node_modules/@prisma
COPY --from=builder --chown=node:node /app/node_modules/bcryptjs ./node_modules/bcryptjs
COPY --chown=node:node prisma ./prisma
ARG APP_COMMIT=dev
ENV APP_COMMIT=$APP_COMMIT
ARG APP_VERSION=
ENV APP_VERSION=$APP_VERSION
COPY --chown=node:node scripts ./scripts
COPY aio/secrets.sh /usr/local/lib/tvtender-aio/secrets.sh
COPY aio/entrypoint.sh /usr/local/bin/tvtender-aio
COPY aio/backup.sh /usr/local/bin/backup
RUN chmod 755 /usr/local/bin/tvtender-aio /usr/local/bin/backup

VOLUME /config
EXPOSE 3100
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:3100/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/tvtender-aio"]
