#!/usr/bin/env bash
# ====================================================================
# Aprovisionamiento del Backend en CentOS 9 Stream (192.168.56.20)
# ====================================================================
set -euo pipefail

echo "============================================================"
echo ">>> [Backend-CentOS9] Iniciando aprovisionamiento del Backend..."
echo "============================================================"

echo ">>> [Backend-CentOS9] Instalando herramientas base y dependencias..."
dnf install -y curl git gcc-c++ make python3 || true

echo ">>> [Backend-CentOS9] Instalando Node.js 20..."
if ! command -v node >/dev/null 2>&1; then
    dnf module enable -y nodejs:20 || true
    dnf install -y nodejs npm || {
        echo "Usando repositorio NodeSource como alternativa..."
        curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
        dnf install -y nodejs
    }
fi

NODE_BIN=$(command -v node)
echo "Node.js instalado: $($NODE_BIN -v) en $NODE_BIN | NPM: $(npm -v)"

echo ">>> [Backend-CentOS9] Configurando reglas de firewall y SELinux para el puerto 4000..."
# Desactiva temporalmente el bloqueo de SELinux en puertos y llamadas de red
setenforce 0 2>/dev/null || true
sed -i 's/^SELINUX=.*/SELINUX=permissive/' /etc/selinux/config 2>/dev/null || true

if systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-port=4000/tcp || true
    firewall-cmd --reload || true
else
    echo "Firewalld no activo; puerto 4000 accesible."
fi

# ====================================================================
# Copiar el proyecto al sistema de archivos nativo de Linux (/opt)
# ====================================================================
APP_DIR="/opt/calendarunite/backend"
echo ">>> [Backend-CentOS9] Preparando directorio nativo en $APP_DIR..."
mkdir -p "$APP_DIR"

cp -f /var/www/backend/package*.json "$APP_DIR/"
cp -f /var/www/backend/tsconfig*.json "$APP_DIR/" 2>/dev/null || true
cp -rf /var/www/backend/src "$APP_DIR/"
cp -rf /var/www/backend/dist "$APP_DIR/" 2>/dev/null || true
if [ -d "/var/www/backend/uploads" ]; then
    cp -rf /var/www/backend/uploads "$APP_DIR/"
else
    mkdir -p "$APP_DIR/uploads"
fi

cd "$APP_DIR"

echo ">>> [Backend-CentOS9] Configurando variables de entorno (.env para MySQL/MariaDB)..."
cat << 'EOF' > "$APP_DIR/.env"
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

echo ">>> [Backend-CentOS9] Verificando conexión a MariaDB/MySQL (192.168.56.10:3307)..."
for i in {1..20}; do
    if python3 -c "import socket; s = socket.socket(); s.connect(('192.168.56.10', 3307)); s.close()" 2>/dev/null; then
        echo "Base de datos MariaDB disponible en 192.168.56.10:3307."
        break
    fi
    echo "Esperando que MariaDB responda (intento $i/20)..."
    sleep 2
done

echo ">>> [Backend-CentOS9] Instalando dependencias de Node.js en Linux..."
npm install --omit=dev || npm install

if [ ! -f "$APP_DIR/dist/index.js" ]; then
    echo "Compilando TypeScript a JavaScript..."
    npm install
    npm run build
fi

chown -R vagrant:vagrant /opt/calendarunite

echo ">>> [Backend-CentOS9] Registrando servicio systemd 'calendarunite-backend'..."
cat << EOF > /etc/systemd/system/calendarunite-backend.service
[Unit]
Description=CalendarUnite Backend API (Node.js/Express)
After=network.target

[Service]
Type=simple
User=vagrant
WorkingDirectory=$APP_DIR
EnvironmentFile=$APP_DIR/.env
ExecStart=$NODE_BIN $APP_DIR/dist/index.js
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable calendarunite-backend
systemctl restart calendarunite-backend

echo "============================================================"
echo ">>> [Backend-CentOS9] Backend listo y corriendo en http://192.168.56.20:4000"
echo "============================================================"
