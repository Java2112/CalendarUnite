# ====================================================================
# Dockerfile Multi-Stage - CalendarUnite Frontend (Angular 22 + Nginx)
# ====================================================================
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

# ====================================================================
# Etapa de Producción con Nginx
# ====================================================================
FROM nginx:alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist/CalendarUnite/browser /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
