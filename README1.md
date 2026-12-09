# Proyek Akhir Sistem Operasi — Kelompok 4

## Implementasi Web Server Linux Menggunakan Apache, Virtual Host, dan SSL/TLS

Repository ini berisi dokumentasi dan berkas pendukung proyek akhir Mata Kuliah Sistem Operasi oleh Kelompok 4, Program Studi Teknik Informatika, Universitas Maritim Raja Ali Haji.

## Deskripsi Proyek

Proyek ini mengimplementasikan web server pada Ubuntu Linux menggunakan Apache HTTP Server. Kegiatan meliputi instalasi dan konfigurasi Apache, pengelolaan dua website menggunakan Virtual Host, penerapan SSL/TLS untuk HTTPS, konfigurasi firewall, serta pengujian layanan dan penggunaan sumber daya server.

Dua domain lokal yang digunakan:
- `situs1.local`
- `situs2.local`

Alamat IP server yang tercantum dalam laporan adalah `192.168.1.6`.

**Catatan:** Nginx dibahas pada landasan teori laporan. Implementasi praktik yang didokumentasikan berfokus pada Apache HTTP Server.

## Tujuan

1. Mengetahui prinsip dan mekanisme web server pada Linux.
2. Menerapkan instalasi dan konfigurasi Apache.
3. Mengatur Virtual Host agar server melayani dua website.
4. Mengatur firewall untuk mengelola akses layanan server.
5. Menerapkan SSL/TLS agar website dapat diakses melalui HTTPS.
6. Menguji ketersediaan, keamanan koneksi, performa, dan penggunaan sumber daya web server.

## Teknologi dan Perangkat

| Teknologi/Perangkat | Kegunaan |
|---|---|
| Ubuntu 24.04.5 LTS | Sistem operasi server |
| Oracle VM VirtualBox | Menjalankan Ubuntu secara virtual |
| Apache HTTP Server (Apache2) | Layanan web server |
| Virtual Host | Mengelola dua website pada satu server |
| OpenSSL | Membuat dan memeriksa sertifikat SSL/TLS |
| UFW | Mengatur akses jaringan |
| curl | Memeriksa respons HTTP dan HTTPS |
| ApacheBench (`ab`) | Pengujian beban web server |
| `systemctl`, `ss`, `free`, `df`, `vmstat`, `htop` | Pemeriksaan layanan, port, dan sumber daya |

## Arsitektur Singkat

1. Ubuntu dijalankan sebagai server di VirtualBox.
2. Apache menerima permintaan dari komputer client.
3. Virtual Host mengarahkan permintaan berdasarkan domain ke direktori website yang sesuai.
4. Permintaan HTTP diarahkan ke HTTPS.
5. Sertifikat SSL/TLS self-signed digunakan untuk koneksi HTTPS.
6. UFW mengatur akses jaringan yang diperlukan.

## Domain dan Direktori Website

| Domain | Direktori |
|---|---|
| `situs1.local` | `/var/www/situs1` |
| `situs2.local` | `/var/www/situs2` |

Pemetaan domain lokal pada file `hosts` komputer client mengikuti alamat IP server. Contoh berdasarkan laporan:

```text
192.168.1.6 situs1.local
192.168.1.6 situs2.local
```

Jika alamat IP server berubah, pemetaan tersebut perlu disesuaikan.

## Pengujian

Pengujian yang dilakukan dan didokumentasikan dalam laporan meliputi:
- Pemeriksaan sintaks konfigurasi dan status layanan Apache.
- Pemeriksaan port HTTP dan HTTPS.
- Pengujian akses domain dan respons HTTP/HTTPS menggunakan `curl`.
- Pemeriksaan sertifikat SSL/TLS.
- Pemeriksaan status firewall UFW.
- Pengujian beban menggunakan ApacheBench.
- Pemantauan memori, penyimpanan, proses, dan aktivitas sistem menggunakan `free`, `df`, `vmstat`, serta `htop`.
- Pemeriksaan error log Apache.

### Ringkasan hasil dalam laporan

- Pemeriksaan konfigurasi Apache menghasilkan `Syntax OK`.
- Apache mendengarkan koneksi pada port 80 dan 443.
- Kedua Virtual Host menampilkan website yang berbeda.
- Permintaan HTTP diarahkan ke HTTPS dan pemeriksaan HTTPS memperoleh respons `200 OK`.
- Sertifikat yang digunakan bersifat self-signed sehingga browser menampilkan peringatan kepercayaan sertifikat.
- Hasil ApacheBench bervariasi menurut tingkat konkurensi; beberapa percobaan pada konkurensi lebih tinggi mencatat failed requests.

Rincian hasil terdapat pada folder `hasil-uji/`. Angka tersebut merupakan ringkasan dokumentasi laporan, bukan jaminan hasil pada pengujian lain.

## Struktur Repository

```text
.
├── README.md
├── .gitignore
├── skrip/
│   └── web_server_kel4.sh
├── konfigurasi/
│   ├── situs1.conf
│   ├── situs2.conf
│   └── security.conf
├── hasil-uji/
│   ├── status-apache.txt
│   ├── hasil-curl.txt
│   ├── hasil-benchmark.txt
│   ├── monitoring-resource.txt
│   ├── firewall-port.txt
│   ├── tls-sertifikat.txt
│   └── log-troubleshooting.txt
└── dokumen/
    └── README.txt
```

File konfigurasi dalam repository merupakan berkas dokumentasi/contoh. Periksa kesesuaiannya dengan konfigurasi server aktual sebelum digunakan. Skrip otomasi juga harus ditinjau sebelum dijalankan.

## Cara Menjalankan

Langkah umum pada Ubuntu:
1. Pastikan Ubuntu berjalan dan jaringan telah dikonfigurasi.
2. Instal Apache dan perangkat pendukung.
3. Siapkan direktori serta file website pada `/var/www/`.
4. Atur Virtual Host untuk `situs1.local` dan `situs2.local`.
5. Siapkan sertifikat SSL/TLS dan aktifkan modul SSL Apache.
6. Atur firewall untuk mengizinkan port layanan yang diperlukan.
7. Tambahkan pemetaan domain pada file `hosts` komputer client.
8. Periksa konfigurasi Apache, lalu uji website melalui browser atau `curl`.

Skrip `skrip/web_server_kel4.sh` disediakan sebagai bantuan otomasi. Tinjau dan sesuaikan skrip sebelum menjalankannya. Jangan jalankan pada server yang sudah memiliki konfigurasi penting tanpa pemeriksaan dan pencadangan terlebih dahulu.

## Keamanan

- Sertifikat proyek ini adalah self-signed untuk penggunaan dan pengujian lokal.
- Browser dapat menampilkan peringatan karena sertifikat tidak diterbitkan oleh Certificate Authority publik yang dipercaya secara bawaan.
- Jangan mengunggah private key (`.key`, `.pem`), password, token, atau informasi rahasia.
- Jangan memasukkan tangkapan layar yang menampilkan kredensial atau data sensitif.

## Anggota Kelompok 4

| Nama | NIM |
|---|---|
| Fikri Enggaransyah | 2501020087 |
| M. Farizqi Fahmi | 2501020083 |
| Putra Ali Syahbana | 2501020088 |
| Rahma Nur Zulaika | 2501020055 |
| Raja Romero | 2501020068 |
| Ramlan Leonardo Napitupulu | 2501020102 |

## Institusi

Program Studi Teknik Informatika  
Fakultas Teknik dan Teknologi Kemaritiman  
Universitas Maritim Raja Ali Haji  
2026
