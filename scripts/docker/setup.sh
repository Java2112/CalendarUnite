#!/usr/bin/env bash
# ====================================================================
# Aprovisionamiento de VM Docker Host: Ubuntu 22.04 LTS (192.168.56.40)
# Instala Docker Engine + Docker Compose y levanta CalendarUnite
# ====================================================================
set -euo pipefail

echo "============================================================"
echo ">>> [Docker-VM] Instalando Docker Engine y Docker Compose..."
echo "============================================================"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y ca-certificates curl gnupg lsb-release

install -m 0755 -d /etc/apt/keyrings
if [ ! -f /etc/apt/keyrings/docker.gpg ]; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg
fi

ARCH=$(dpkg --print-architecture)
CODENAME=$(. /etc/os-release && echo "$VERSION_CODENAME")
echo \
  "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  ${CODENAME} stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

usermod -aG docker vagrant || true
systemctl enable docker
systemctl start docker

echo ">>> [Docker-VM] Preparando directorio de despliegue /opt/calendarunite-docker..."
DEPLOY_DIR="/opt/calendarunite-docker"
mkdir -p "$DEPLOY_DIR/scripts/db"
cp -f /vagrant/docker-compose.yml "$DEPLOY_DIR/"
cp -f /vagrant/scripts/db/init_mysql.sql "$DEPLOY_DIR/scripts/db/"

if [ -f /vagrant/.env ]; then
    cp -f /vagrant/.env "$DEPLOY_DIR/.env"
elif [ -f /vagrant/.env.example ]; then
    cp -f /vagrant/.env.example "$DEPLOY_DIR/.env"
fi

# Copiar fuentes si se construye localmente desde la VM
cp -rf /vagrant/backend "$DEPLOY_DIR/"
cp -rf /vagrant/frontend "$DEPLOY_DIR/"

cd "$DEPLOY_DIR"
echo ">>> [Docker-VM] Levantando contenedores con docker compose..."
docker compose up -d --build

echo "============================================================"
echo ">>> [Docker-VM] Contenedores CalendarUnite activos:"
docker compose ps
echo ">>> Frontend: http://192.168.56.40:8088 (o http://localhost:8088)"
echo ">>> Backend:  http://192.168.56.40:4000/api/health"
echo ">>> MySQL:    192.168.56.40:3307 (usuario: kuiner)"
echo "============================================================"
