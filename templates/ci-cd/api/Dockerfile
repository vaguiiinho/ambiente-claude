# syntax=docker/dockerfile:1
# Major LTS do Node; mantenha igual a node-version em .github/workflows/ci.yml.
ARG NODE_VERSION=26

FROM node:${NODE_VERSION}-alpine AS build
WORKDIR /app
COPY package.json package-lock.json prisma.config.ts ./
COPY prisma ./prisma
RUN npm ci
COPY . .
RUN npm run build

FROM node:${NODE_VERSION}-alpine AS production-dependencies
WORKDIR /app
COPY package.json package-lock.json ./
# --ignore-scripts pula o postinstall do projeto; o rebuild baixa só o engine das migrations,
# que precisa estar na imagem (em produção o usuário node não pode gravar em node_modules).
RUN npm ci --omit=dev --ignore-scripts && npm rebuild @prisma/engines

FROM node:${NODE_VERSION}-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
COPY --from=production-dependencies /app/node_modules ./node_modules
COPY --from=build /app/package.json /app/prisma.config.ts ./
COPY --from=build /app/prisma ./prisma
COPY --from=build /app/dist ./dist
USER node
EXPOSE 3001
# As migrations rodam em deploy.sh, antes da troca de versão. `prisma` precisa estar em "dependencies".
CMD ["node", "dist/main.js"]
