# syntax=docker/dockerfile:1

FROM node:24-slim AS base
RUN corepack enable && corepack prepare yarn@4.17.1 --activate

# ── Build ───────────────────────────────────────────────────────────────────
FROM base AS builder
WORKDIR /app

COPY . .
RUN yarn install --immutable
RUN yarn build

# ── Run ─────────────────────────────────────────────────────────────────────
FROM node:24-slim AS runner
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
