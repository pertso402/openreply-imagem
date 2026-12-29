# syntax=docker/dockerfile:1
# Igual ao Dockerfile oficial, com cache do npm e nova tentativa se a rede falhar.
FROM node:20-slim AS build
WORKDIR /app
ADD https://github.com/diwennee/openreply.git#553bd17c48b1b58d145ad4091377ae1c38e4f320 /app
RUN --mount=type=cache,target=/root/.npm \
  for i in 1 2 3 4 5 6 7 8; do \
    npm ci --prefer-offline --fetch-retries=5 --no-audit --no-fund; \
    if [ -d node_modules/@next/swc-linux-x64-gnu ] && [ -d node_modules/@tailwindcss/oxide-linux-x64-gnu ] && [ -d node_modules/lightningcss-linux-x64-gnu ] && [ -d node_modules/@img/sharp-linux-x64 ] && npm ls >/dev/null 2>&1; then echo "DEPS OK tentativa $i"; exit 0; fi; \
    echo "tentativa $i incompleta"; \
  done; npm ls | tail -5; exit 1
RUN npm run build

FROM node:20-slim AS runner
WORKDIR /app
ENV NODE_ENV=production
RUN for i in 1 2 3 4 5; do apt-get update && apt-get install -y --no-install-recommends wget ca-certificates && break; done; command -v wget && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/.next ./.next
COPY --from=build /app/app/generated ./app/generated
COPY --from=build /app/public ./public
COPY --from=build /app/lib ./lib
COPY --from=build /app/worker ./worker
COPY --from=build /app/prisma ./prisma
COPY --from=build /app/scripts ./scripts
COPY --from=build /app/prisma.config.ts ./prisma.config.ts
COPY --from=build /app/next.config.ts ./next.config.ts
COPY --from=build /app/tsconfig.json ./tsconfig.json
COPY --from=build /app/package.json ./package.json
# Embute o motor de migracao do Prisma, para nao baixar nada ao ligar.
RUN for i in 1 2 3 4 5 6; do DATABASE_URL=postgresql://x:x@localhost:5432/x npx prisma version && exit 0; done; exit 1
EXPOSE 3000
CMD ["npm", "run", "start"]
