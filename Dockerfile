FROM node:24-alpine

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --omit=dev

COPY server ./server
COPY public ./public

# Ensure leaderboard data directory is writable by non-root containers (e.g. Hugging Face Spaces)
RUN mkdir -p /app/server/data && chmod -R 777 /app/server/data

ENV NODE_ENV=production
ENV PORT=7860
EXPOSE 7860

CMD ["node", "server/index.js"]
