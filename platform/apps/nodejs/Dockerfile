FROM registry.corp.local/library/node:22-alpine
WORKDIR /app
COPY src/package.json ./
RUN npm install --omit=dev
COPY src/ ./
ENV NODE_ENV=production
USER node
EXPOSE 3000
CMD ["node", "server.js"]
