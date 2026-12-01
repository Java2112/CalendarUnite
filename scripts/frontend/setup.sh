#!/usr/bin/env bash
# ====================================================================
# Aprovisionamiento del Frontend en Debian 12 (192.168.56.30)
# ====================================================================
set -euo pipefail

echo "============================================================"
echo ">>> [Frontend-Debian] Iniciando aprovisionamiento del Frontend..."
echo "============================================================"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl nginx git

mkdir -p /var/www/html/calendarue

# Si los archivos compilados de Angular ya existen en la carpeta compartida, copiarlos directamente
if [ -d "/var/www/frontend/dist/CalendarUnite/browser" ] && [ -f "/var/www/frontend/dist/CalendarUnite/browser/index.html" ]; then
    echo ">>> [Frontend-Debian] Copiando bundle compilado de Angular..."
    cp -r /var/www/frontend/dist/CalendarUnite/browser/* /var/www/html/calendarue/
else
    echo ">>> [Frontend-Debian] Compilación no encontrada. Compilando en Linux nativo..."
    if ! command -v node >/dev/null 2>&1; then
        echo "Instalando Node.js..."
        curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
        apt-get install -y nodejs
    fi

    # Copiar a /opt para compilar en sistema de archivos nativo de Linux (sin bloqueos de symlinks de VirtualBox)
    BUILD_DIR="/opt/calendarunite/frontend"
    mkdir -p "$BUILD_DIR"
    cp -f /var/www/frontend/package*.json "$BUILD_DIR/"
    cp -f /var/www/frontend/angular.json "$BUILD_DIR/"
    cp -f /var/www/frontend/tsconfig*.json "$BUILD_DIR/"
    cp -rf /var/www/frontend/src "$BUILD_DIR/"
    cp -rf /var/www/frontend/public "$BUILD_DIR/" 2>/dev/null || true

    cd "$BUILD_DIR"
    npm install
    npm run build
    cp -r "$BUILD_DIR/dist/CalendarUnite/browser/"* /var/www/html/calendarue/
fi

# Ajustar permisos para el servidor web Nginx
chown -R www-data:www-data /var/www/html/calendarue
chmod -R 755 /var/www/html/calendarue

echo ">>> [Frontend-Debian] Configurando Nginx con Reverse Proxy y soporte Angular SPA en puerto no-default 8088..."
cat << 'EOF' > /etc/nginx/sites-available/calendarue
server {
    listen 8088 default_server;
    listen [::]:8088 default_server;
    listen 80;
    listen [::]:80;
    server_name _;

    root /var/www/html/calendarue;
    index index.html;

    # Soporte para Angular SPA (Single Page Application)
    location / {
        try_files $uri $uri/ /index.html;
    }

    # Proxy reverso hacia la máquina de Backend (CentOS 9 Stream en puerto 4000)
    location /api/ {
        proxy_pass http://192.168.56.20:4000/api/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }

    # Proxy reverso para archivos y reglamentos subidos
    location /uploads/ {
        proxy_pass http://192.168.56.20:4000/uploads/;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
    }

    # Caché y optimización de archivos estáticos
    location ~* \.(?:ico|css|js|gif|jpe?g|png|woff2?|eot|ttf|svg)$ {
        expires 1y;
        add_header Cache-Control "public";
        access_log off;
    }
}
EOF

# Habilita el virtual host
rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/calendarue /etc/nginx/sites-enabled/calendarue

echo ">>> [Frontend-Debian] Probando y reiniciando Nginx..."
nginx -t
systemctl restart nginx
systemctl enable nginx

echo "============================================================"
echo ">>> [Frontend-Debian] Frontend listo y activo en http://192.168.56.30"
echo ">>> [Host Windows] Puedes acceder desde tu navegador en http://localhost:8080"
echo "============================================================"
