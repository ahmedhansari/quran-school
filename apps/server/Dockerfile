# Build from the repository root:  docker build -f apps/server/Dockerfile .
FROM node:22-slim
ENV NODE_ENV=production PNPM_HOME=/pnpm
RUN npm install -g pnpm@10.28.0
WORKDIR /app
# Dependencies first, so a code change does not reinstall them. The build needs the dev tools (nest, prisma).
COPY pnpm-workspace.yaml pnpm-lock.yaml ./
COPY apps/server/package.json apps/server/
RUN pnpm install --frozen-lockfile --prod=false
COPY apps/server apps/server
COPY packages packages
WORKDIR /app/apps/server
RUN pnpm prisma generate && pnpm build
EXPOSE 3000
CMD ["node", "scripts/start-hosted.mjs"]
