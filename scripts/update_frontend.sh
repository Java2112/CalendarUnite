#!/usr/bin/env bash
set -e

echo ">>> [Frontend] Actualizando configuracion de Nginx (Puerto 8088 y proxy hacia backend en 4000)..."
cat << 'EOF' | sudo tee /etc/nginx/sites-available/calendarue > /dev/null
server {
    listen 8088 default_server;
    listen [::]:8088 default_server;
    listen 80;
    listen [::]:80;
    server_name _;

    root /var/www/html/calendarue;
    index index.html;

    # Soporte para Angular SPA
    location / {
        try_files $uri $uri/ /index.html;
    }

    # Proxy reverso hacia Backend en CentOS (puerto 4000)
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

    # Proxy reverso para archivos subidos
    location /uploads/ {
        proxy_pass http://192.168.56.20:4000/uploads/;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
    }
}
EOF

echo ">>> [Frontend] Copiando bundle compilado de Angular a /var/www/html/calendarue/..."
sudo mkdir -p /var/www/html/calendarue
sudo cp -r /var/www/frontend/dist/CalendarUnite/browser/* /var/www/html/calendarue/
sudo chown -R www-data:www-data /var/www/html/calendarue
sudo chmod -R 755 /var/www/html/calendarue

echo ">>> [Frontend] Probando y reiniciando servidor web Nginx..."
sudo nginx -t
sudo systemctl restart nginx
sleep 1
sudo systemctl status nginx --no-pager | head -n 10
echo ">>> [Frontend] ¡Frontend sincronizado y activo en puerto 8088 (y 80)!"
