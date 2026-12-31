#!/usr/bin/env bash
set -euo pipefail

echo "[1/5] Installing Apache2, PHP, MySQL, and Git..."
sudo apt update
sudo apt install -y apache2 php php-mysql mysql-server git openssl net-tools

echo "[2/5] Configuring MySQL database and user for DVWA..."
sudo mysql <<'EOF'
CREATE DATABASE IF NOT EXISTS dvwa;
CREATE USER IF NOT EXISTS 'dvwa'@'localhost' IDENTIFIED BY 'p@ssw0rd';
CREATE USER IF NOT EXISTS 'dvwa'@'127.0.0.1' IDENTIFIED BY 'p@ssw0rd';
GRANT ALL PRIVILEGES ON dvwa.* TO 'dvwa'@'localhost';
GRANT ALL PRIVILEGES ON dvwa.* TO 'dvwa'@'127.0.0.1';
FLUSH PRIVILEGES;
EOF

echo "[3/5] Cloning and configuring DVWA..."
cd /var/www/html
if [ ! -d "/var/www/html/DVWA" ]; then
  sudo git clone https://github.com/digininja/DVWA.git
fi
sudo cp -n /var/www/html/DVWA/config/config.inc.php.dist /var/www/html/DVWA/config/config.inc.php
sudo chown -R www-data:www-data /var/www/html/DVWA
sudo chmod -R 755 /var/www/html/DVWA

echo "[4/5] Moving Apache listening port from 80 to 8080..."
sudo sed -i 's/^Listen 80$/Listen 8080/' /etc/apache2/ports.conf
sudo sed -i 's/<VirtualHost \*:80>/<VirtualHost *:8080>/' /etc/apache2/sites-available/000-default.conf
sudo sed -i -E 's|DocumentRoot\s+/var/www/html.*|DocumentRoot /var/www/html/DVWA|' /etc/apache2/sites-available/000-default.conf

echo "[5/5] Restarting Apache2..."
sudo apache2ctl configtest
sudo systemctl restart apache2

echo "[SUCCESS] DVWA backend is running on port 8080."
