FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends openssl && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npx prisma generate && mkdir -p /data/uploads && chown node:node /data/uploads
ENV NODE_ENV=production
USER node
EXPOSE 5000
CMD ["node", "src/server.js"]
