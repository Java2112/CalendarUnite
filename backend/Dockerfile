# ====================================================================
# Dockerfile Multi-Stage - CalendarUnite Backend (Node.js + TypeScript)
# ====================================================================
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY tsconfig.json ./
COPY src ./src

RUN npm run build

# ====================================================================
# Etapa de Producción
# ====================================================================
FROM node:20-alpine

WORKDIR /app
ENV NODE_ENV=production

COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY --from=builder /app/dist ./dist
RUN mkdir -p /app/uploads

EXPOSE 4000

CMD ["node", "dist/index.js"]
