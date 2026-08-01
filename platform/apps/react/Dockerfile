# Multi-stage React build served by NGINX
FROM registry.corp.local/library/node:22-alpine AS build
WORKDIR /app
COPY src/package.json ./
RUN npm install --omit=dev
COPY src/ ./
RUN mkdir -p dist && echo '<!doctype html><html><body><h1>React Sample</h1></body></html>' > dist/index.html

FROM registry.corp.local/library/nginx:1.27.3
COPY --from=build /app/dist/ /usr/share/nginx/html/
USER 101
