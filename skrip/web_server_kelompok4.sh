#!/usr/bin/env bash
#=====================================================================
# web_server_kelompok4.sh
# Project Akhir Sistem Operasi (INF11106) - Kelompok 4
# Web Server Linux: Apache + Virtual Host + HTTPS (self-signed) + UFW
#
# Domain lokal  : situs1.local dan situs2.local
# Sistem        : Ubuntu 24.04 LTS (dijalankan di mesin virtual)
#
# CARA PAKAI (jalankan di terminal Ubuntu, satu langkah setiap kali
# lebih disarankan supaya screenshot tiap langkah mudah diambil):
#
#   sudo bash web_server_kelompok4.sh 1      -> langkah 1 saja
#   sudo bash web_server_kelompok4.sh 2      -> langkah 2 saja
#   ...
#   sudo bash web_server_kelompok4.sh        -> semua langkah 1-10
#
# OPSIONAL (membatasi SSH hanya dari jaringan lokal, langkah 7):
#   sudo SSH_SUBNET=192.168.1.0/24 bash web_server_kelompok4.sh 7
#
# Skrip ini aman dijalankan ulang (idempotent) pada sebagian besar
# langkah. Private key TIDAK boleh diunggah ke GitHub.
#=====================================================================
set -euo pipefail

#---------------------------------------------------------------------
# BAGIAN 0 - PENGATURAN DASAR
# Variabel di sini dipakai oleh semua langkah. Ubah hanya jika perlu.
#---------------------------------------------------------------------
SITUS1="situs1.local"                       # domain website pertama
SITUS2="situs2.local"                       # domain website kedua
WEBROOT="${WEBROOT:-/var/www}"              # induk folder website
SITES_DIR="${SITES_DIR:-/etc/apache2/sites-available}"
CERT_DIR="/etc/ssl/certs"                   # lokasi sertifikat (.crt)
KEY_DIR="/etc/ssl/private"                  # lokasi private key (.key)
SSH_SUBNET="${SSH_SUBNET:-}"                # kosong = SSH dari mana saja

# Hasil pengujian disimpan di folder pengguna yang menjalankan sudo
USER_ASAL="${SUDO_USER:-root}"
HOME_ASAL="$(getent passwd "$USER_ASAL" | cut -d: -f6)"
HASIL_DIR="${HASIL_DIR:-${HOME_ASAL}/hasil_uji}"

# Fungsi kecil untuk menampilkan judul tiap langkah di layar
judul() {
    echo
    echo "=============================================================="
    echo " $*"
    echo "=============================================================="
}

#---------------------------------------------------------------------
# LANGKAH 1 - UPDATE SISTEM
# Untuk apa : memperbarui daftar paket dan versi paket Ubuntu agar
#             instalasi berikutnya memakai paket terbaru.
# Catatan   : dua perintah perbaikan dpkg dijalankan lebih dulu karena
#             pada praktik pernah muncul proses dpkg yang terhenti.
#---------------------------------------------------------------------
langkah_1() {
    judul "LANGKAH 1 - Update sistem"
    dpkg --configure -a || true                 # selesaikan proses dpkg yang tertunda
    apt-get --fix-broken install -y || true     # perbaiki paket rusak bila ada
    apt-get update                              # ambil daftar paket terbaru
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y   # pasang pembaruan
}

#---------------------------------------------------------------------
# LANGKAH 2 - INSTALASI APACHE DAN PAKET PENDUKUNG
# Untuk apa : memasang web server Apache dan alat pendukung.
#   apache2        : web server utama
#   apache2-utils  : berisi ApacheBench (ab) untuk uji beban
#   openssl        : membuat sertifikat TLS
#   ufw            : firewall
#   openssh-server : akses administrasi jarak jauh
#   curl, htop     : alat uji dan pemantauan
#---------------------------------------------------------------------
langkah_2() {
    judul "LANGKAH 2 - Instalasi Apache dan paket pendukung"
    apt-get install -y apache2 apache2-utils openssl ufw openssh-server curl htop
    systemctl enable --now apache2              # jalankan sekarang + otomatis saat boot
    systemctl status apache2 --no-pager -l | sed -n '1,8p'
}

#---------------------------------------------------------------------
# LANGKAH 3 - MEMBUAT DUA WEBSITE
# Untuk apa : membuat folder, index.html, dan style.css untuk situs1
#             dan situs2. Isi halaman sengaja berbeda supaya hasil
#             virtual host mudah dibedakan di browser.
#---------------------------------------------------------------------
buat_situs() {
    local domain="$1" judul_halaman="$2" keterangan="$3"
    local nama="${domain%%.*}"                  # situs1.local -> situs1
    local dir="${WEBROOT}/${nama}"

    mkdir -p "$dir"

    cat > "${dir}/index.html" <<HTML_EOF
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${judul_halaman}</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <main>
    <h1>${judul_halaman}</h1>
    <p>${keterangan}</p>
    <p class="info">Domain: ${domain} | Web server: Apache | Kelompok 4 Sistem Operasi</p>
  </main>
</body>
</html>
HTML_EOF

    cat > "${dir}/style.css" <<'CSS_EOF'
body {
  font-family: Arial, Helvetica, sans-serif;
  background: #f2f5f9;
  color: #1f2933;
  margin: 0;
  display: flex;
  min-height: 100vh;
  align-items: center;
  justify-content: center;
}
main {
  background: #ffffff;
  padding: 2rem 3rem;
  border-radius: 8px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.15);
  text-align: center;
}
h1 { margin-top: 0; }
.info { color: #52606d; font-size: 0.9rem; }
CSS_EOF

    # Pemilik dan izin: www-data (user Apache) memiliki folder;
    # folder 755 dan file 644 agar bisa dibaca tetapi tidak sembarang diubah.
    chown -R www-data:www-data "$dir"
    find "$dir" -type d -exec chmod 755 {} \;
    find "$dir" -type f -exec chmod 644 {} \;
    echo "Website ${domain} dibuat di ${dir}"
}

langkah_3() {
    judul "LANGKAH 3 - Membuat dua website"
    buat_situs "$SITUS1" "Selamat Datang di Situs 1" "Virtual host pertama"
    buat_situs "$SITUS2" "Selamat Datang di Situs 2" "Virtual host kedua"
    ls -l "$WEBROOT"
}

#---------------------------------------------------------------------
# LANGKAH 4 - SERTIFIKAT SSL/TLS (SELF-SIGNED)
# Untuk apa : mengaktifkan modul ssl dan membuat sertifikat + private
#             key untuk tiap domain. Self-signed dipakai karena domain
#             .local tidak bisa memakai Let's Encrypt.
#   -x509 -nodes     : sertifikat langsung jadi, key tanpa passphrase
#   -days 365        : berlaku 365 hari
#   -newkey rsa:2048 : kunci RSA 2048 bit
#   subjectAltName   : nama domain yang dikenali browser
#   chmod 600        : hanya pemilik (root) yang boleh membaca key
#---------------------------------------------------------------------
buat_sertifikat() {
    local domain="$1"
    local key="${KEY_DIR}/${domain}.key"
    local crt="${CERT_DIR}/${domain}.crt"

    if [[ -f "$key" && -f "$crt" ]]; then
        echo "Sertifikat ${domain} sudah ada, dilewati."
        return
    fi
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "$key" -out "$crt" \
        -subj "/CN=${domain}" \
        -addext "subjectAltName=DNS:${domain}"
    chmod 600 "$key"
    chmod 644 "$crt"
    echo "Sertifikat ${domain} dibuat."
}

langkah_4() {
    judul "LANGKAH 4 - Sertifikat SSL/TLS self-signed"
    a2enmod ssl
    mkdir -p "$KEY_DIR" "$CERT_DIR"
    buat_sertifikat "$SITUS1"
    buat_sertifikat "$SITUS2"
    ls -l "${KEY_DIR}/${SITUS1}.key" "${KEY_DIR}/${SITUS2}.key" \
          "${CERT_DIR}/${SITUS1}.crt" "${CERT_DIR}/${SITUS2}.crt"
}

#---------------------------------------------------------------------
# LANGKAH 5 - KONFIGURASI VIRTUAL HOST
# Untuk apa : satu server melayani dua website berdasarkan nama domain.
#   Blok *:80  : menerima HTTP lalu mengalihkan (301) ke HTTPS
#   Blok *:443 : melayani HTTPS (ServerName, DocumentRoot, sertifikat,
#                private key) dan menonaktifkan directory listing
#   Log        : masing-masing situs punya error log dan access log
#---------------------------------------------------------------------
buat_vhost() {
    local domain="$1"
    local nama="${domain%%.*}"
    cat > "${SITES_DIR}/${nama}.conf" <<VHOST_EOF
<VirtualHost *:80>
    ServerName ${domain}
    Redirect permanent / https://${domain}/
    ErrorLog \${APACHE_LOG_DIR}/${nama}_error.log
    CustomLog \${APACHE_LOG_DIR}/${nama}_access.log combined
</VirtualHost>

<VirtualHost *:443>
    ServerName ${domain}
    DocumentRoot ${WEBROOT}/${nama}

    SSLEngine on
    SSLCertificateFile ${CERT_DIR}/${domain}.crt
    SSLCertificateKeyFile ${KEY_DIR}/${domain}.key

    <Directory ${WEBROOT}/${nama}>
        Options -Indexes
        AllowOverride None
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/${nama}_ssl_error.log
    CustomLog \${APACHE_LOG_DIR}/${nama}_ssl_access.log combined
</VirtualHost>
VHOST_EOF
    echo "Virtual host ${domain} dibuat: ${SITES_DIR}/${nama}.conf"
}

langkah_5() {
    judul "LANGKAH 5 - Konfigurasi Virtual Host"
    buat_vhost "$SITUS1"
    buat_vhost "$SITUS2"
}

#---------------------------------------------------------------------
# LANGKAH 6 - AKTIVASI WEBSITE DAN PEMUATAN ULANG APACHE
# Untuk apa : menghubungkan konfigurasi ke Apache.
#   a2ensite     : mengaktifkan situs1.conf dan situs2.conf
#   a2dissite    : menonaktifkan halaman default 000-default.conf
#   ServerName   : menetapkan nama global agar tidak muncul peringatan
#   configtest   : memeriksa sintaks (harus tampil "Syntax OK")
#---------------------------------------------------------------------
langkah_6() {
    judul "LANGKAH 6 - Aktivasi website dan reload Apache"
    a2ensite "${SITUS1%%.*}.conf" "${SITUS2%%.*}.conf"
    a2dissite 000-default.conf || true
    echo "ServerName localhost" > /etc/apache2/conf-available/servername.conf
    a2enconf servername
    apache2ctl configtest
    systemctl restart apache2
    ls -l /etc/apache2/sites-enabled/
}

#---------------------------------------------------------------------
# LANGKAH 7 - FIREWALL (UFW) DAN SSH
# Untuk apa : menolak semua koneksi masuk kecuali yang diperlukan.
#   Port 22  : SSH (administrasi jarak jauh)
#   Port 80  : HTTP
#   Port 443 : HTTPS
# SSH diizinkan SEBELUM firewall diaktifkan agar tidak terkunci.
# Jika SSH_SUBNET diisi (mis. 192.168.1.0/24), SSH hanya diizinkan dari
# jaringan lokal tersebut, sesuai rancangan keamanan pada Bab III.
#---------------------------------------------------------------------
langkah_7() {
    judul "LANGKAH 7 - Firewall UFW dan SSH"
    systemctl enable --now ssh
    ufw default deny incoming
    ufw default allow outgoing
    if [[ -n "$SSH_SUBNET" ]]; then
        ufw allow from "$SSH_SUBNET" to any port 22 proto tcp
        echo "SSH dibatasi dari ${SSH_SUBNET}"
    else
        ufw allow OpenSSH
        echo "SSH diizinkan dari mana saja (SSH_SUBNET tidak diisi)"
    fi
    ufw allow 80/tcp
    ufw allow 443/tcp
    ufw --force enable
    ufw status verbose
}

#---------------------------------------------------------------------
# LANGKAH 8 - HARDENING DASAR APACHE
# Untuk apa : mengurangi informasi dan celah yang tidak perlu.
#   ServerTokens Prod     : hanya menampilkan "Apache" tanpa versi
#   ServerSignature Off   : menghilangkan tanda tangan di halaman error
#   TraceEnable Off       : mematikan metode HTTP TRACE
#   Header keamanan       : nosniff, SAMEORIGIN, Referrer-Policy
#   SSLProtocol           : hanya TLS 1.2 dan 1.3 (TLS lama dimatikan)
#   Options -Indexes      : directory listing mati (sudah di langkah 5)
#---------------------------------------------------------------------
langkah_8() {
    judul "LANGKAH 8 - Hardening dasar Apache"
    local sec="/etc/apache2/conf-available/security.conf"

    sed -i 's/^ServerTokens .*/ServerTokens Prod/' "$sec"
    sed -i 's/^ServerSignature .*/ServerSignature Off/' "$sec"

    a2enmod headers
    cat > /etc/apache2/conf-available/hardening-kelompok4.conf <<'HARD_EOF'
TraceEnable Off

<IfModule mod_headers.c>
    Header always set X-Content-Type-Options "nosniff"
    Header always set X-Frame-Options "SAMEORIGIN"
    Header always set Referrer-Policy "no-referrer-when-downgrade"
</IfModule>

<IfModule mod_ssl.c>
    SSLProtocol -all +TLSv1.2 +TLSv1.3
</IfModule>
HARD_EOF
    a2enconf security hardening-kelompok4
    apache2ctl configtest
    systemctl restart apache2
    grep -E '^(ServerTokens|ServerSignature)' "$sec"
}

#---------------------------------------------------------------------
# LANGKAH 9 - NAMA DOMAIN LOKAL
# Untuk apa : domain .local tidak ada di DNS, jadi dipetakan lewat file
#             hosts. Di server, pemetaan ke 127.0.0.1 supaya curl dan
#             ab di server bisa memakai nama domain. Di laptop client,
#             file hosts harus diisi dengan IP server (ditampilkan di
#             bawah) agar browser bisa membuka situs1.local/situs2.local.
#---------------------------------------------------------------------
langkah_9() {
    judul "LANGKAH 9 - Pemetaan domain lokal"
    if ! grep -q "${SITUS1}" /etc/hosts; then
        echo "127.0.0.1 ${SITUS1} ${SITUS2}" >> /etc/hosts
    fi
    local ip
    ip="$(hostname -I | awk '{print $1}')"
    echo "Baris berikut ditambahkan ke file hosts di LAPTOP CLIENT:"
    echo "    ${ip} ${SITUS1}"
    echo "    ${ip} ${SITUS2}"
    echo "Windows: C:\\Windows\\System32\\drivers\\etc\\hosts (Notepad sebagai Administrator)"
    echo "Linux/Mac: /etc/hosts"
}

#---------------------------------------------------------------------
# LANGKAH 10 - PENGUJIAN
# Untuk apa : menjalankan pengujian sesuai Bab V dan menyimpan seluruh
#             keluaran ke folder hasil_uji (bukti untuk laporan/GitHub).
#   1  Ketersediaan layanan (systemctl, port LISTEN)
#   2  Pengalihan HTTP ke HTTPS (curl -I)
#   3  Respons HTTPS kedua domain (curl -kI)
#   4  Konten virtual host berbeda (curl -sk)
#   5  Sertifikat TLS (openssl x509 dan s_client)
#   6  Directory listing mati (harus 403)
#   7  Firewall (ufw status)
#   8  Response time (10 kali curl)
#   9  Throughput ApacheBench: concurrency 10, 50, 100
#   10 CPU/RAM (free, vmstat, top) dan error log
# PENTING: angka di Bab V harus disalin dari file hasil_uji,
#          bukan diperkirakan.
#---------------------------------------------------------------------
simpan() {   # simpan "judul" nama_file perintah...
    local j="$1" f="$2"; shift 2
    {
        echo "### ${j}"
        echo "\$ $*"
        "$@" 2>&1 || echo "(perintah selesai dengan kode $?)"
        echo
    } | tee -a "${HASIL_DIR}/${f}"
}

uji_ab() {   # uji_ab jumlah_permintaan concurrency
    local n="$1" c="$2"
    local f="${HASIL_DIR}/ab_n${n}_c${c}.txt"
    ab -n "$n" -c "$c" "https://${SITUS1}/" > "$f" 2>&1 || true
    echo "--- ab -n ${n} -c ${c} ---"
    grep -E "Complete requests|Failed requests|Requests per second|Time per request|Time taken" "$f" || true
}

langkah_10() {
    judul "LANGKAH 10 - Pengujian"
    mkdir -p "$HASIL_DIR"

    # 1. Ketersediaan layanan
    simpan "1. Status layanan Apache" 01_ketersediaan.txt systemctl is-active apache2
    simpan "1. Sintaks konfigurasi" 01_ketersediaan.txt apache2ctl configtest
    simpan "1. Port yang LISTEN" 01_ketersediaan.txt bash -c "ss -tlnp | grep -E ':(22|80|443)\b'"

    # 2. Redirect HTTP -> HTTPS
    simpan "2. Redirect situs1" 02_redirect.txt curl -sI "http://${SITUS1}/"
    simpan "2. Redirect situs2" 02_redirect.txt curl -sI "http://${SITUS2}/"

    # 3. Respons HTTPS (opsi -k karena sertifikat self-signed)
    simpan "3. HTTPS situs1" 03_https.txt curl -skI "https://${SITUS1}/"
    simpan "3. HTTPS situs2" 03_https.txt curl -skI "https://${SITUS2}/"

    # 4. Virtual host: isi harus berbeda
    simpan "4. Isi situs1" 04_virtualhost.txt bash -c "curl -sk https://${SITUS1}/ | grep -E '<h1>|<p>'"
    simpan "4. Isi situs2" 04_virtualhost.txt bash -c "curl -sk https://${SITUS2}/ | grep -E '<h1>|<p>'"

    # 5. Sertifikat TLS
    simpan "5. Sertifikat situs1" 05_sertifikat.txt openssl x509 -in "${CERT_DIR}/${SITUS1}.crt" -noout -subject -issuer -dates
    simpan "5. Sertifikat situs2" 05_sertifikat.txt openssl x509 -in "${CERT_DIR}/${SITUS2}.crt" -noout -subject -issuer -dates
    simpan "5. Versi TLS dan cipher" 05_sertifikat.txt bash -c "echo | openssl s_client -connect ${SITUS1}:443 -servername ${SITUS1} 2>/dev/null | grep -E 'Protocol|Cipher'"

    # 6. Directory listing mati: folder tanpa index.html harus 403
    mkdir -p "${WEBROOT}/situs1/uji-direktori"
    simpan "6. Folder tanpa index (harus 403)" 06_hardening.txt curl -skI "https://${SITUS1}/uji-direktori/"
    simpan "6. Header server (tanpa versi)" 06_hardening.txt bash -c "curl -skI https://${SITUS1}/ | grep -iE '^(server|x-content-type-options|x-frame-options|referrer-policy)'"
    rmdir "${WEBROOT}/situs1/uji-direktori"

    # 7. Firewall
    simpan "7. Status UFW" 07_firewall.txt ufw status verbose

    # 8. Response time: 10 kali curl, lalu rata-rata
    echo "### 8. Response time (10 permintaan, detik)" | tee -a "${HASIL_DIR}/08_response_time.txt"
    for i in $(seq 1 10); do
        curl -sk -o /dev/null -w "%{time_total}\n" "https://${SITUS1}/"
    done | tee -a "${HASIL_DIR}/08_response_time.txt" \
         | awk '{s+=$1; n++} END {printf "Rata-rata: %.6f detik dari %d permintaan\n", s/n, n}' \
         | tee -a "${HASIL_DIR}/08_response_time.txt"

    # 9. Throughput ApacheBench
    simpan "9. Info mesin" 09_info_mesin.txt bash -c "lsb_release -d; nproc; free -h; df -h /"
    uji_ab 1000 10
    uji_ab 1000 50
    uji_ab 1000 100

    # 10. CPU/RAM sebelum, saat, dan sesudah beban
    simpan "10. RAM sebelum uji" 10_cpu_ram.txt free -h
    vmstat 1 > "${HASIL_DIR}/10_vmstat_saat_uji.txt" &
    local vm_pid=$!
    ab -n 100000 -c 10 "https://${SITUS1}/" > "${HASIL_DIR}/ab_n100000_c10.txt" 2>&1 || true
    kill "$vm_pid" 2>/dev/null || true
    wait "$vm_pid" 2>/dev/null || true
    echo "--- ab -n 100000 -c 10 ---"
    grep -E "Failed requests|Requests per second|Time taken" "${HASIL_DIR}/ab_n100000_c10.txt" || true
    simpan "10. RAM sesudah uji" 10_cpu_ram.txt free -h
    simpan "10. Snapshot proses (top)" 10_cpu_ram.txt bash -c "top -b -n 1 | sed -n '1,15p'"

    # Error log Apache
    simpan "Error log (20 baris terakhir)" 11_error_log.txt tail -n 20 /var/log/apache2/error.log

    chown -R "${USER_ASAL}:${USER_ASAL}" "$HASIL_DIR" 2>/dev/null || true
    echo
    echo "Selesai. Hasil tersimpan di: ${HASIL_DIR}"
    echo "Salin angka asli dari file tersebut ke Bab V. Jangan memperkirakan."
}

#---------------------------------------------------------------------
# PROGRAM UTAMA - memilih langkah dari argumen
#---------------------------------------------------------------------
pakai() {
    echo "Pemakaian: sudo bash $0 [1-10 | semua]"
    echo "  1 Update sistem          6 Aktivasi website"
    echo "  2 Instal Apache          7 Firewall UFW dan SSH"
    echo "  3 Buat dua website       8 Hardening"
    echo "  4 Sertifikat TLS         9 Domain lokal"
    echo "  5 Virtual host          10 Pengujian"
}

main() {
    if [[ $EUID -ne 0 ]]; then
        echo "Jalankan dengan sudo: sudo bash $0 [langkah]"
        exit 1
    fi
    case "${1:-semua}" in
        1) langkah_1 ;;
        2) langkah_2 ;;
        3) langkah_3 ;;
        4) langkah_4 ;;
        5) langkah_5 ;;
        6) langkah_6 ;;
        7) langkah_7 ;;
        8) langkah_8 ;;
        9) langkah_9 ;;
        10) langkah_10 ;;
        semua)
            for n in 1 2 3 4 5 6 7 8 9 10; do "langkah_${n}"; done ;;
        *) pakai; exit 1 ;;
    esac
}

# main hanya berjalan jika file dijalankan langsung (bukan di-source)
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
