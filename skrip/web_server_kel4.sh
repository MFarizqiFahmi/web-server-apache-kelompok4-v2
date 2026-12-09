#!/usr/bin/env bash
set -euo pipefail

# Skrip otomasi contoh berdasarkan laporan proyek Kelompok 4.
# Tinjau konfigurasi sebelum dijalankan pada server yang sudah berisi data.
# Halaman sederhana hanya dibuat jika index.html belum tersedia.

if [[ "${EUID}" -ne 0 ]]; then
  echo "Jalankan dengan sudo: sudo bash web_server_kel4.sh"
  exit 1
fi

SERVER_IP="${SERVER_IP:-192.168.1.6}"
WEB1_ROOT="/var/www/situs1"
WEB2_ROOT="/var/www/situs2"
APACHE_CONF_DIR="/etc/apache2/sites-available"

 echo "[1/8] Memasang kebutuhan..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y apache2 apache2-utils openssh-server openssl ufw curl

echo "[2/8] Menyiapkan direktori website..."
mkdir -p "$WEB1_ROOT" "$WEB2_ROOT"
if [[ ! -f "$WEB1_ROOT/index.html" ]]; then
cat > "$WEB1_ROOT/index.html" <<'HTML'
<!doctype html><html lang="id"><head><meta charset="utf-8"><title>Situs 1</title></head><body><h1>Selamat Datang di Situs 1</h1></body></html>
HTML
fi
if [[ ! -f "$WEB2_ROOT/index.html" ]]; then
cat > "$WEB2_ROOT/index.html" <<'HTML'
<!doctype html><html lang="id"><head><meta charset="utf-8"><title>Situs 2</title></head><body><h1>Selamat Datang di Situs 2</h1></body></html>
HTML
fi
chown -R www-data:www-data "$WEB1_ROOT" "$WEB2_ROOT"
find "$WEB1_ROOT" "$WEB2_ROOT" -type d -exec chmod 755 {} \;
find "$WEB1_ROOT" "$WEB2_ROOT" -type f -exec chmod 644 {} \;

echo "[3/8] Membuat sertifikat self-signed jika belum tersedia..."
for domain in situs1.local situs2.local; do
  cert="/etc/ssl/certs/${domain}.crt"
  key="/etc/ssl/private/${domain}.key"
  if [[ ! -f "$cert" || ! -f "$key" ]]; then
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
      -keyout "$key" -out "$cert" \
      -subj "/CN=${domain}" \
      -addext "subjectAltName=DNS:${domain}"
    chmod 600 "$key"
    chmod 644 "$cert"
  else
    echo "Sertifikat $domain sudah ada; tidak ditimpa."
  fi
done

echo "[4/8] Mengaktifkan modul Apache..."
a2enmod ssl
a2enmod headers
a2enmod rewrite

echo "[5/8] Membuat Virtual Host..."
cat > "$APACHE_CONF_DIR/situs1.conf" <<'APACHE'
<VirtualHost *:80>
    ServerName situs1.local
    Redirect permanent / https://situs1.local/
</VirtualHost>
<VirtualHost *:443>
    ServerName situs1.local
    DocumentRoot /var/www/situs1
    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/situs1.local.crt
    SSLCertificateKeyFile /etc/ssl/private/situs1.local.key
    <Directory /var/www/situs1>
        Options -Indexes
        AllowOverride All
        Require all granted
    </Directory>
    ErrorLog ${APACHE_LOG_DIR}/situs1_error.log
    CustomLog ${APACHE_LOG_DIR}/situs1_access.log combined
</VirtualHost>
APACHE

cat > "$APACHE_CONF_DIR/situs2.conf" <<'APACHE'
<VirtualHost *:80>
    ServerName situs2.local
    Redirect permanent / https://situs2.local/
</VirtualHost>
<VirtualHost *:443>
    ServerName situs2.local
    DocumentRoot /var/www/situs2
    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/situs2.local.crt
    SSLCertificateKeyFile /etc/ssl/private/situs2.local.key
    <Directory /var/www/situs2>
        Options -Indexes
        AllowOverride All
        Require all granted
    </Directory>
    ErrorLog ${APACHE_LOG_DIR}/situs2_error.log
    CustomLog ${APACHE_LOG_DIR}/situs2_access.log combined
</VirtualHost>
APACHE

a2ensite situs1.conf
a2ensite situs2.conf
a2dissite 000-default.conf || true

echo "[6/8] Menerapkan hardening dasar Apache..."
cat > /etc/apache2/conf-available/kelompok4-security.conf <<'APACHE'
ServerTokens Prod
ServerSignature Off
<Directory /var/www/>
    Options -Indexes
</Directory>
<IfModule mod_headers.c>
    Header always set X-Content-Type-Options "nosniff"
    Header always set X-Frame-Options "SAMEORIGIN"
    Header always set Referrer-Policy "strict-origin-when-cross-origin"
</IfModule>
SSLProtocol all -SSLv3 -TLSv1 -TLSv1.1
APACHE
a2enconf kelompok4-security
printf 'ServerName localhost\n' > /etc/apache2/conf-available/kelompok4-servername.conf
a2enconf kelompok4-servername

echo "[7/8] Mengatur firewall UFW..."
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw default deny incoming
ufw default allow outgoing
ufw --force enable

echo "[8/8] Memeriksa konfigurasi dan menjalankan Apache..."
apache2ctl configtest
systemctl enable apache2
systemctl restart apache2
systemctl --no-pager --full status apache2 || true

echo
echo "Selesai. Periksa pemetaan domain pada file hosts komputer client."
echo "Jika IP server masih sama, tambahkan baris berikut pada file hosts client:"
echo "${SERVER_IP} situs1.local"
echo "${SERVER_IP} situs2.local"
echo "Sertifikat bersifat self-signed dan dapat memunculkan peringatan browser."
echo "Skrip membuat halaman sederhana hanya jika index.html belum tersedia."
