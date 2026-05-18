# syntax=docker/dockerfile:1.7

# ---------- Build stage ----------
FROM node:22-alpine AS builder

WORKDIR /build

COPY package.json package-lock.json tsconfig.json ./
RUN npm ci

COPY src ./src
RUN npm run build

# ---------- Runtime stage ----------
FROM node:22-alpine AS runtime

WORKDIR /app

ENV NODE_ENV=production \
    GMAIL_CREDENTIALS_PATH=/app/data/credentials.json \
    GMAIL_TOKEN_PATH=/app/data/token.json

COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY --from=builder /build/dist ./dist

RUN mkdir -p /app/data && \
    addgroup -g 1001 -S mcp && \
    adduser -S -u 1001 -G mcp mcp && \
    chown -R mcp:mcp /app

USER mcp

# OAuth callback listener (only used during `auth` subcommand)
EXPOSE 3456

# `serve` (default) runs the stdio MCP server.
# `auth` runs the one-time browser-based OAuth flow.
ENTRYPOINT ["node"]
CMD ["dist/index.js"]
