#!/usr/bin/env bash
# ====================================================================
# Aprovisionamiento de MariaDB + phpMyAdmin con SSL (Modo Seguro)
# Sistema Operativo: Ubuntu 22.04 LTS (IP: 192.168.56.10)
# ====================================================================
set -euo pipefail

echo "============================================================"
echo ">>> [DB-Ubuntu] Instalando MariaDB, Apache2 y PHP..."
echo "============================================================"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y mariadb-server apache2 php libapache2-mod-php \
    php-mysql php-mbstring php-zip php-gd php-json php-curl php-xml curl unzip openssl

# ====================================================================
# 1. Configurar MariaDB para permitir conexiones remotas
# ====================================================================
echo ">>> [DB-Ubuntu] Configurando MariaDB..."
systemctl start mariadb
systemctl enable mariadb

# Habilita bind-address en 0.0.0.0 para que el Backend (192.168.56.20) se conecte
sed -i "s/bind-address.*/bind-address = 0.0.0.0/" /etc/mysql/mariadb.conf.d/50-server.cnf 2>/dev/null || true

# Configura puerto no por defecto 3307 para MariaDB
if grep -q "^#*port\s*=" /etc/mysql/mariadb.conf.d/50-server.cnf 2>/dev/null; then
    sed -i 's/^#*port\s*=.*/port = 3307/' /etc/mysql/mariadb.conf.d/50-server.cnf 2>/dev/null || true
else
    sed -i '/\[mysqld\]/a port = 3307' /etc/mysql/mariadb.conf.d/50-server.cnf 2>/dev/null || true
fi

# Optimización crucial: Desactiva resolución inversa de DNS (elimina el retardo de 5 a 10 segundos por consulta en VMs)
if ! grep -q "skip-name-resolve" /etc/mysql/mariadb.conf.d/50-server.cnf; then
    sed -i "/\[mysqld\]/a skip-name-resolve\nskip-host-cache" /etc/mysql/mariadb.conf.d/50-server.cnf 2>/dev/null || true
fi

# Configura superusuario UNICO 'kuiner' y elimina por completo a root y admin
mariadb -e "CREATE USER IF NOT EXISTS 'kuiner'@'%' IDENTIFIED BY 'Kuiner610*'; GRANT ALL PRIVILEGES ON *.* TO 'kuiner'@'%' WITH GRANT OPTION;" 2>/dev/null || true
mariadb -e "CREATE USER IF NOT EXISTS 'kuiner'@'localhost' IDENTIFIED BY 'Kuiner610*'; GRANT ALL PRIVILEGES ON *.* TO 'kuiner'@'localhost' WITH GRANT OPTION;" 2>/dev/null || true
mariadb -e "DROP USER IF EXISTS 'root'@'%', 'root'@'localhost', 'admin'@'%', 'admin'@'localhost'; FLUSH PRIVILEGES;" 2>/dev/null || true

# Ejecuta el script de creación de la base de datos calendarunite y sus tablas con el usuario kuiner
if [ -f /vagrant/scripts/db/init_mysql.sql ]; then
    echo ">>> [DB-Ubuntu] Inicializando base de datos 'calendarunite' en MariaDB..."
    mariadb -u kuiner -p'Kuiner610*' < /vagrant/scripts/db/init_mysql.sql 2>/dev/null || true
fi

systemctl restart mariadb

# ====================================================================
# 2. Instalar phpMyAdmin
# ====================================================================
echo ">>> [DB-Ubuntu] Instalando phpMyAdmin..."
PMA_DIR="/usr/share/phpmyadmin"
if [ ! -f "$PMA_DIR/index.php" ]; then
    mkdir -p "$PMA_DIR"
    curl -fsSL https://files.phpmyadmin.net/phpMyAdmin/5.2.1/phpMyAdmin-5.2.1-all-languages.tar.gz | tar -xz --strip-components=1 -C "$PMA_DIR"
    mkdir -p "$PMA_DIR/tmp"
    chown -R www-data:www-data "$PMA_DIR"
fi

# Configuración básica de phpMyAdmin
cat << 'EOF' > "$PMA_DIR/config.inc.php"
<?php
declare(strict_types=1);

$cfg['blowfish_secret'] = 'CalendarUnite2026SuperSecretKey32CharsLong!';

$i = 0;
$i++;
$cfg['Servers'][$i]['auth_type'] = 'cookie';
$cfg['Servers'][$i]['host'] = 'localhost';
$cfg['Servers'][$i]['port'] = 3307;
$cfg['Servers'][$i]['compress'] = false;
$cfg['Servers'][$i]['AllowNoPassword'] = false;

$cfg['UploadDir'] = '';
$cfg['SaveDir'] = '';
$cfg['TempDir'] = '/usr/share/phpmyadmin/tmp';
EOF

chown www-data:www-data "$PMA_DIR/config.inc.php"
chmod 644 "$PMA_DIR/config.inc.php"

# ====================================================================
# 3. Configurar Apache con SSL / TLS (Modo Seguro HTTPS)
# ====================================================================
echo ">>> [DB-Ubuntu] Generando certificado SSL autofirmado..."
mkdir -p /etc/ssl/private /etc/ssl/certs
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/calendarue-ssl.key \
  -out /etc/ssl/certs/calendarue-ssl.crt \
  -subj "/C=CO/ST=Bogota/L=Bogota/O=CalendarUE/CN=192.168.56.10"

# Habilitar módulos de Apache
a2enmod ssl rewrite headers

# Configurar VirtualHost SSL Seguro en puerto 443
cat << 'EOF' > /etc/apache2/sites-available/phpmyadmin-ssl.conf
<IfModule mod_ssl.c>
<VirtualHost _default_:443>
    ServerName 192.168.56.10
    ServerAdmin admin@unite.edu.co
    DocumentRoot /var/www/html

    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/calendarue-ssl.crt
    SSLCertificateKeyFile /etc/ssl/private/calendarue-ssl.key

    Alias /phpmyadmin /usr/share/phpmyadmin

    <Directory /usr/share/phpmyadmin>
        Options FollowSymLinks
        DirectoryIndex index.php
        AllowOverride All
        Require all granted
    </Directory>

    <Directory /usr/share/phpmyadmin/setup>
        Require all denied
    </Directory>

    <Directory /usr/share/phpmyadmin/libraries>
        Require all denied
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/phpmyadmin_ssl_error.log
    CustomLog ${APACHE_LOG_DIR}/phpmyadmin_ssl_access.log combined
</VirtualHost>
</IfModule>
EOF

# Redirección obligatoria HTTP (80) -> HTTPS (443) (Modo Seguro)
cat << 'EOF' > /etc/apache2/sites-available/000-default.conf
<VirtualHost *:80>
    ServerName 192.168.56.10
    Redirect permanent / https://192.168.56.10/phpmyadmin
</VirtualHost>
EOF

# Redirigir la raíz HTTPS a /phpmyadmin
cat << 'EOF' > /var/www/html/index.html
<!DOCTYPE html>
<html>
<head>
    <meta http-equiv="refresh" content="0; url=/phpmyadmin">
</head>
<body>
    <p>Redirigiendo a <a href="/phpmyadmin">phpMyAdmin Modo Seguro</a>...</p>
</body>
</html>
EOF

a2ensite phpmyadmin-ssl.conf
a2ensite 000-default.conf
systemctl restart apache2

echo "============================================================"
echo ">>> [DB-Ubuntu] MariaDB y phpMyAdmin en MODO SEGURO listos:"
echo ">>> URL: https://192.168.56.10/phpmyadmin"
echo ">>> Usuario: root  |  Contraseña: 1234"
echo "============================================================"
