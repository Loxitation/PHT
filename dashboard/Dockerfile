# Build stage
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Serve stage
FROM nginx:1.27-alpine AS serve
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY generate-runtime-config.sh /generate-runtime-config.sh
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /generate-runtime-config.sh /docker-entrypoint.sh
EXPOSE 80
# Both read at container startup, not build time - see generate-runtime-config.sh. Neither
# default references any real deployment address/domain/IP:
#   API_BASE_URL empty = same-origin (the browser calls relative /api/... paths, proxied below).
#   API_UPSTREAM is the internal Docker-network address this container's nginx proxies /api/ to.
ENV API_BASE_URL=""
ENV API_UPSTREAM="http://api:8000"
ENTRYPOINT ["/docker-entrypoint.sh"]
