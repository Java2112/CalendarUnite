#!/usr/bin/env bash
set -e

echo ">>> [DB] Configurando puerto no-default 3307 y optimizaciones en MariaDB..."
CONF_FILE="/etc/mysql/mariadb.conf.d/50-server.cnf"

# 1. Configura bind-address en 0.0.0.0
sudo sed -i "s/bind-address.*/bind-address = 0.0.0.0/" "$CONF_FILE" 2>/dev/null || true

# 2. Desactiva resolucion DNS inversa
if ! grep -q "skip-name-resolve" "$CONF_FILE" 2>/dev/null; then
    sudo sed -i '/\[mysqld\]/a skip-name-resolve\nskip-host-cache' "$CONF_FILE" 2>/dev/null || true
fi

# 3. Configura puerto 3307 (No Default)
if grep -q "^#*port\s*=" "$CONF_FILE" 2>/dev/null; then
    sudo sed -i 's/^#*port\s*=.*/port = 3307/' "$CONF_FILE" 2>/dev/null || true
else
    sudo sed -i '/\[mysqld\]/a port = 3307' "$CONF_FILE" 2>/dev/null || true
fi

echo ">>> [DB] Determinando metodo de conexion actual..."
# Detecta como autenticar antes de migrar
CLI_AUTH=""
if sudo mariadb -u kuiner -p'Kuiner610*' -e "SELECT 1;" >/dev/null 2>&1; then
    CLI_AUTH="sudo mariadb -u kuiner -pKuiner610*"
elif sudo mariadb -u root -p1234 -e "SELECT 1;" >/dev/null 2>&1; then
    CLI_AUTH="sudo mariadb -u root -p1234"
elif sudo mariadb -e "SELECT 1;" >/dev/null 2>&1; then
    CLI_AUTH="sudo mariadb"
else
    CLI_AUTH="sudo mariadb"
fi

echo ">>> [DB] Configurando superusuario unico: kuiner (remoto y local)..."
$CLI_AUTH << 'EOF'
-- 1. Garantiza el usuario kuiner con todos los privilegios de administrador
CREATE USER IF NOT EXISTS 'kuiner'@'%' IDENTIFIED BY 'Kuiner610*';
ALTER USER 'kuiner'@'%' IDENTIFIED BY 'Kuiner610*';
GRANT ALL PRIVILEGES ON *.* TO 'kuiner'@'%' WITH GRANT OPTION;

CREATE USER IF NOT EXISTS 'kuiner'@'localhost' IDENTIFIED BY 'Kuiner610*';
ALTER USER 'kuiner'@'localhost' IDENTIFIED BY 'Kuiner610*';
GRANT ALL PRIVILEGES ON *.* TO 'kuiner'@'localhost' WITH GRANT OPTION;

-- 2. Elimina al usuario root y a admin para dejar UNICAMENTE a kuiner
DROP USER IF EXISTS 'root'@'%';
DROP USER IF EXISTS 'root'@'localhost';
DROP USER IF EXISTS 'root'@'127.0.0.1';
DROP USER IF EXISTS 'root'@'::1';
DROP USER IF EXISTS 'admin'@'%';
DROP USER IF EXISTS 'admin'@'localhost';

FLUSH PRIVILEGES;
EOF

echo ">>> [DB] Verificando e inicializando tablas con init_mysql.sql..."
if [ -f /vagrant/scripts/db/init_mysql.sql ]; then
    sudo mariadb -u kuiner -p'Kuiner610*' < /vagrant/scripts/db/init_mysql.sql 2>/dev/null || true
fi

echo ">>> [DB] Actualizando phpMyAdmin para conectarse al puerto 3307..."
PMA_CONF="/usr/share/phpmyadmin/config.inc.php"
if [ -f "$PMA_CONF" ]; then
    if ! grep -q "\['port'\]" "$PMA_CONF"; then
        sudo sed -i "/\['host'\]/a \$cfg['Servers'][\$i]['port'] = 3307;" "$PMA_CONF"
    else
        sudo sed -i "s/\['port'\]\s*=.*/\['port'\] = 3307;/" "$PMA_CONF"
    fi
fi

echo ">>> [DB] Reiniciando MariaDB y Apache..."
sudo systemctl restart mariadb
sudo systemctl restart apache2 2>/dev/null || true

echo ">>> [DB] Verificando estado en puerto 3307..."
sleep 1
sudo mariadb -u kuiner -p'Kuiner610*' -P 3307 -e "SELECT User, Host FROM mysql.user;"
echo ">>> [DB] ¡Listo! MariaDB operando en el puerto 3307 y UNICAMENTE con el usuario kuiner."
