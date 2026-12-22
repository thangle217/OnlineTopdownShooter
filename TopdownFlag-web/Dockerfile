FROM node:24-bookworm-slim

WORKDIR /app
ENV NODE_ENV=production \
    PORT=3001 \
    TOPDOWNFLAG_DB=/app/data/topdownflag.sqlite

COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund \
    && mkdir -p /app/data && chown node:node /app/data

COPY server.mjs ./
COPY server ./server
COPY dist ./dist
COPY public/game ./public/game

USER node
VOLUME ["/app/data"]
EXPOSE 3001
CMD ["node", "server.mjs"]
