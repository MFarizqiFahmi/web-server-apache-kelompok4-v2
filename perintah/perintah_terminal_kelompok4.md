# Daftar Perintah Terminal — Kelompok 4

Web Server Linux: Apache + Virtual Host + HTTPS (self-signed) + UFW
Domain: `situs1.local` dan `situs2.local` | Ubuntu 24.04 LTS (VM)

Semua langkah di bawah sudah diotomatisasi oleh `skrip/web_server_kelompok4.sh`.
Daftar ini dipakai bila ingin mengetik manual satu per satu. Ambil screenshot
setiap langkah untuk Bab IV, dan catat kendala yang benar-benar muncul.

---

## 1. Update sistem
```bash
sudo apt update
sudo apt upgrade -y
```
Bila muncul pesan dpkg terhenti:
```bash
sudo dpkg --configure -a
sudo apt --fix-broken install -y
```
- `apt update` mengambil daftar paket terbaru, `apt upgrade` memasang pembaruannya.
- Dua perintah perbaikan menyelesaikan proses dpkg yang tertunda.

## 2. Cek alamat IP server
```bash
ip a
```
Catat alamat IPv4 pada antarmuka jaringan (misalnya enp0s3). IP ini dipakai di file hosts client.

## 3. Instalasi Apache dan paket pendukung
```bash
sudo apt install apache2 apache2-utils openssl ufw openssh-server curl htop -y
sudo systemctl enable --now apache2
systemctl status apache2
```
- `apache2-utils` berisi ApacheBench (`ab`) untuk uji beban.
- `enable --now` menjalankan Apache sekarang dan otomatis saat boot.
- Tekan `q` untuk keluar dari tampilan status. Harus terlihat `active (running)`.

## 4. Membuat dua website
```bash
sudo mkdir -p /var/www/situs1 /var/www/situs2
echo '<h1>Selamat Datang di Situs 1</h1><p>Virtual host pertama</p>' | sudo tee /var/www/situs1/index.html
echo '<h1>Selamat Datang di Situs 2</h1><p>Virtual host kedua</p>' | sudo tee /var/www/situs2/index.html
sudo chown -R www-data:www-data /var/www/situs1 /var/www/situs2
sudo chmod -R 755 /var/www/situs1 /var/www/situs2
```
Isi halaman dibuat berbeda agar virtual host mudah dibedakan. Versi lengkap (HTML dan CSS) ada di folder `website/`.

## 5. Sertifikat SSL/TLS self-signed
```bash
sudo a2enmod ssl
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/situs1.local.key \
  -out /etc/ssl/certs/situs1.local.crt \
  -subj "/CN=situs1.local" \
  -addext "subjectAltName=DNS:situs1.local"
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/situs2.local.key \
  -out /etc/ssl/certs/situs2.local.crt \
  -subj "/CN=situs2.local" \
  -addext "subjectAltName=DNS:situs2.local"
sudo chmod 600 /etc/ssl/private/situs1.local.key /etc/ssl/private/situs2.local.key
```
- Self-signed dipakai karena domain `.local` tidak bisa memakai Let's Encrypt.
- `chmod 600` membatasi akses private key. **Jangan unggah file `.key` ke GitHub.**

## 6. Virtual host
Buat `sudo nano /etc/apache2/sites-available/situs1.conf`:
```apache
<VirtualHost *:80>
    ServerName situs1.local
    Redirect permanent / https://situs1.local/
    ErrorLog ${APACHE_LOG_DIR}/situs1_error.log
    CustomLog ${APACHE_LOG_DIR}/situs1_access.log combined
</VirtualHost>

<VirtualHost *:443>
    ServerName situs1.local
    DocumentRoot /var/www/situs1
    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/situs1.local.crt
    SSLCertificateKeyFile /etc/ssl/private/situs1.local.key
    <Directory /var/www/situs1>
        Options -Indexes
        AllowOverride None
        Require all granted
    </Directory>
    ErrorLog ${APACHE_LOG_DIR}/situs1_ssl_error.log
    CustomLog ${APACHE_LOG_DIR}/situs1_ssl_access.log combined
</VirtualHost>
```
Ulangi untuk `situs2.conf` dengan semua `situs1` diganti `situs2`.
Simpan di nano dengan `Ctrl+O`, `Enter`, lalu `Ctrl+X`.

- Blok port 80 mengalihkan HTTP ke HTTPS (status 301).
- Blok port 443 melayani HTTPS dan mematikan directory listing.

## 7. Aktivasi website
```bash
sudo a2ensite situs1.conf situs2.conf
sudo a2dissite 000-default.conf
echo "ServerName localhost" | sudo tee /etc/apache2/conf-available/servername.conf
sudo a2enconf servername
sudo apache2ctl configtest
sudo systemctl restart apache2
ls /etc/apache2/sites-enabled/
```
`configtest` harus menampilkan `Syntax OK`.

## 8. Firewall UFW dan SSH
```bash
sudo systemctl enable --now ssh
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
sudo ufw status verbose
```
SSH diizinkan sebelum `ufw enable` agar tidak terkunci. Untuk membatasi SSH hanya dari jaringan lokal (sesuai rancangan Bab III), ganti `sudo ufw allow OpenSSH` dengan:
```bash
sudo ufw allow from 192.168.1.0/24 to any port 22 proto tcp
```
(sesuaikan subnet dengan jaringan kalian).

## 9. Hardening dasar
```bash
sudo sed -i 's/^ServerTokens .*/ServerTokens Prod/' /etc/apache2/conf-available/security.conf
sudo sed -i 's/^ServerSignature .*/ServerSignature Off/' /etc/apache2/conf-available/security.conf
sudo a2enmod headers
sudo nano /etc/apache2/conf-available/hardening-kelompok4.conf
```
Isi `hardening-kelompok4.conf`:
```apache
TraceEnable Off

<IfModule mod_headers.c>
    Header always set X-Content-Type-Options "nosniff"
    Header always set X-Frame-Options "SAMEORIGIN"
    Header always set Referrer-Policy "no-referrer-when-downgrade"
</IfModule>

<IfModule mod_ssl.c>
    SSLProtocol -all +TLSv1.2 +TLSv1.3
</IfModule>
```
Lalu:
```bash
sudo a2enconf security hardening-kelompok4
sudo apache2ctl configtest
sudo systemctl restart apache2
```
- `ServerTokens Prod` dan `ServerSignature Off` menyembunyikan versi server.
- `SSLProtocol` membatasi ke TLS 1.2 dan 1.3.
- `Options -Indexes` (di virtual host) mematikan directory listing.

## 10. Domain lokal
Di **server** (supaya `curl` dan `ab` bisa memakai nama domain):
```bash
echo "127.0.0.1 situs1.local situs2.local" | sudo tee -a /etc/hosts
```
Di **laptop client** (ganti IP sesuai langkah 2), tambahkan ke file hosts:
```
192.168.1.6 situs1.local
192.168.1.6 situs2.local
```
- Windows: `C:\Windows\System32\drivers\etc\hosts` (buka Notepad sebagai Administrator)
- Linux/Mac: `/etc/hosts`

## 11. Pengujian
Buat folder bukti:
```bash
mkdir -p ~/hasil_uji
```

Ketersediaan layanan dan port:
```bash
systemctl is-active apache2
sudo apache2ctl configtest
sudo ss -tlnp | grep -E ':(22|80|443)\b'
```

Pengalihan HTTP ke HTTPS (harus 301) dan respons HTTPS (harus 200):
```bash
curl -I http://situs1.local/
curl -kI https://situs1.local/
curl -kI https://situs2.local/
```
Opsi `-k` dipakai karena sertifikat self-signed.

Isi virtual host (harus berbeda):
```bash
curl -sk https://situs1.local/
curl -sk https://situs2.local/
```

Sertifikat TLS:
```bash
openssl x509 -in /etc/ssl/certs/situs1.local.crt -noout -subject -issuer -dates
echo | openssl s_client -connect situs1.local:443 -servername situs1.local 2>/dev/null | grep -E 'Protocol|Cipher'
```

Directory listing mati (harus 403):
```bash
sudo mkdir /var/www/situs1/uji-direktori
curl -kI https://situs1.local/uji-direktori/
sudo rmdir /var/www/situs1/uji-direktori
```

Firewall:
```bash
sudo ufw status verbose
```

Response time (10 kali, catat dan hitung rata-rata):
```bash
for i in $(seq 1 10); do curl -sk -o /dev/null -w "%{time_total}\n" https://situs1.local/; done
```

Throughput (ApacheBench), ulangi beberapa kali untuk tiap concurrency:
```bash
ab -n 1000 -c 10 https://situs1.local/
ab -n 1000 -c 50 https://situs1.local/
ab -n 1000 -c 100 https://situs1.local/
```
Catat `Failed requests` dan `Requests per second`.

CPU dan RAM (buka terminal kedua saat `ab` berjalan):
```bash
free -h
vmstat 1
htop
```

Error log:
```bash
sudo tail -n 20 /var/log/apache2/error.log
```

> Angka untuk Bab V harus disalin dari hasil nyata, bukan diperkirakan.

---

## Pemeriksaan proses Apache
```bash
ps aux | grep apache2
sudo ss -tulpn | grep apache2
```
Proses utama berjalan sebagai `root`, proses pekerja sebagai `www-data`.

## Troubleshooting umum
| Masalah | Langkah |
|---|---|
| `apt` gagal, tidak ada internet | `ping -c 3 8.8.8.8`, `ip route`, `nmcli device status`, `sudo systemctl restart NetworkManager`; coba hotspot HP bila jaringan membatasi akses |
| dpkg terhenti | `sudo dpkg --configure -a` lalu `sudo apt --fix-broken install -y` |
| `configtest` gagal | Baca baris error yang ditampilkan, biasanya salah ketik di berkas `.conf` atau path sertifikat |
| Browser tidak bisa membuka situs | Periksa file hosts di client, IP server (`ip a`), dan `sudo ufw status` |
| Peringatan "Your connection is not private" | Wajar pada sertifikat self-signed, pilih Advanced lalu lanjutkan |
