FROM node:22.23.5-alpine AS base

ENV PNPM_HOME=/pnpm
ENV PATH=$PNPM_HOME:$PATH

RUN corepack enable

WORKDIR /app

FROM base AS deps

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/api/package.json apps/api/package.json
COPY apps/web/package.json apps/web/package.json

RUN pnpm install --frozen-lockfile

FROM deps AS build

COPY . .

RUN pnpm --filter @hole/api build
RUN pnpm --filter @hole/api deploy --legacy --prod /prod/api

FROM node:22.23.5-alpine AS runtime

RUN apk upgrade --no-cache

WORKDIR /app
ENV NODE_ENV=production

COPY --from=build /prod/api/package.json ./package.json
COPY --from=build /prod/api/node_modules ./node_modules
COPY --from=build /app/apps/api/dist ./dist

EXPOSE 3000 2222

CMD ["node", "dist/main.js"]
