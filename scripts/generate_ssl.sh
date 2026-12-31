#!/usr/bin/env bash
set -euo pipefail

SSL_DIR="/etc/ssl/dvwa"
DOMAIN="dvwa.local"

sudo mkdir -p "$SSL_DIR"
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "$SSL_DIR/dvwa.key" \
  -out "$SSL_DIR/dvwa.crt" \
  -subj "/C=ID/ST=EastJava/L=Surabaya/O=HomeLab/CN=${DOMAIN}"

sudo chmod 600 "$SSL_DIR/dvwa.key"
sudo chmod 644 "$SSL_DIR/dvwa.crt"

echo "[SUCCESS] Generated certificate and key in $SSL_DIR"
