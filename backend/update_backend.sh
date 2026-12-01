#!/usr/bin/env bash
set -e

echo ">>> [Backend] Configurando SELinux en modo permisivo y abriendo puerto 4000..."
sudo setenforce 0 2>/dev/null || true
sudo sed -i 's/^SELINUX=.*/SELINUX=permissive/' /etc/selinux/config 2>/dev/null || true

if systemctl is-active --quiet firewalld; then
    sudo firewall-cmd --permanent --add-port=4000/tcp 2>/dev/null || true
    sudo firewall-cmd --reload 2>/dev/null || true
fi

echo ">>> [Backend] Actualizando variables de entorno (.env con PORT=4000 y DB_PORT=3307)..."
sudo mkdir -p /opt/calendarunite/backend
sudo cat << 'EOF' > /tmp/backend.env
PORT=4000
DB_HOST=192.168.56.10
DB_PORT=3307
DB_USER=kuiner
DB_PASSWORD=Kuiner610*
DB_NAME=calendarunite
DB_TYPE=mysql
JWT_SECRET=super_secret_jwt_key_calendarunite_2026
JWT_EXPIRES_IN=8h
CORS_ORIGIN=*
EOF
sudo cp -f /tmp/backend.env /opt/calendarunite/backend/.env

echo ">>> [Backend] Sincronizando compilacion dist a /opt/calendarunite/backend/..."
sudo cp -rf /var/www/backend/dist /opt/calendarunite/backend/

echo ">>> [Backend] Reiniciando servicio calendarunite-backend..."
sudo systemctl restart calendarunite-backend
sleep 2
sudo systemctl status calendarunite-backend --no-pager | head -n 12
echo ">>> [Backend] Backend actualizado y escuchando en http://0.0.0.0:4000"
