# syntax=docker/dockerfile:1

# Pinned to an exact Node version, Debian release, and digest, so the runtime
# only changes here and .github/workflows/runtime-check.yml can tell weekly
# whether it is vulnerable. Bump all three together:
#   docker buildx imagetools inspect node:<version>-bookworm-slim
FROM node:24.22.3-bookworm-slim@sha256:873f586f3794f52281bd039bf02c048a0be08fde619338f9941bad1eb6b34530 AS runtime

FROM runtime AS base
RUN corepack enable && corepack prepare yarn@4.17.1 --activate

# ── Build ───────────────────────────────────────────────────────────────────
FROM base AS builder
WORKDIR /app

COPY . .
RUN yarn install --immutable
RUN yarn build

# ── Run ─────────────────────────────────────────────────────────────────────
FROM runtime AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV HOSTNAME=0.0.0.0
ENV PORT=3000

# `output: "standalone"` emits a self-contained server plus the minimal
# node_modules subset; static assets and public/ are copied beside it.
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

# The scheduler keeps its state (scheduler.json) in WIND_STATE_DIR. Mount a
# volume here, owned by uid 1000 (the `node` user).
ENV WIND_STATE_DIR=/data
RUN mkdir -p /data && chown node:node /data

USER node
EXPOSE 3000

CMD ["node", "server.js"]
