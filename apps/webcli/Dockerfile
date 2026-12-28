FROM node:22-bookworm-slim AS build
WORKDIR /srv
ENV NEXT_TELEMETRY_DISABLED=1
COPY package.json ./
RUN npm install --no-audit --no-fund next@15 react@19 react-dom@19 typescript@5 @types/node@22 @types/react@19 @types/react-dom@19
COPY app ./app
RUN npm run build && npm prune --omit=dev

FROM node:22-bookworm-slim
WORKDIR /srv
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 PORT=8080
COPY --from=build --chown=node:node /srv/node_modules ./node_modules
COPY --from=build --chown=node:node /srv/.next ./.next
COPY --from=build --chown=node:node /srv/package.json ./
USER node
EXPOSE 8080
CMD ["sh","-c","exec node_modules/.bin/next start -H 0.0.0.0 -p \"$PORT\""]
