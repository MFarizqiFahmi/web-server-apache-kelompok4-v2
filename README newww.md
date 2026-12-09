# Web Server Linux dengan Apache dan SSL/TLS

**Project Akhir Mata Kuliah Sistem Operasi (INF11106)**  
Program Studi Teknik Informatika  
Fakultas Teknik dan Teknologi Kemaritiman  
Universitas Maritim Raja Ali Haji  
Dosen Pengampu: Feri Irawan, S.Kom., M.Kom.

**Kelompok 4 — Implementasi Web Server Linux Menggunakan Apache HTTP Server dan SSL/TLS**

## Deskripsi Proyek

Proyek ini membangun layanan web pada sistem operasi Ubuntu Linux menggunakan Apache HTTP Server. Implementasi mencakup dua website berbasis Virtual Host, yaitu `situs1.local` dan `situs2.local`, penggunaan HTTPS dengan sertifikat self-signed, pengalihan HTTP ke HTTPS, konfigurasi firewall UFW, serta pengamanan dasar Apache.

Pengujian dilakukan untuk memeriksa ketersediaan layanan, akses HTTP dan HTTPS, fungsi Virtual Host, sertifikat TLS, aturan firewall, response time dan throughput, serta penggunaan CPU dan RAM.

> **Ruang lingkup:** Laporan akhir mendokumentasikan implementasi praktik menggunakan Apache HTTP Server. Nginx tidak menjadi bagian dari implementasi dan pengujian pada laporan akhir.

## Anggota Kelompok

| Nama | NIM | Peran / tugas |
|---|---:|---|
| Fikri Enggaransyah | 2501020087 | Penyusunan laporan |
| M. Farizqi Fahmi | 2501020083 | Penyusunan Bab III dan perancangan alur kerja |
| Putra Ali Syahbana | 2501020088 | Implementasi Apache dan pengujian |
| Rahma Nur Zulaika (Ketua) | 2501020055 | Koordinasi kelompok, penyusunan dan revisi akhir laporan |
| Raja Romero | 2501020068 | Pembuatan slide presentasi |
| Ramlan Leonardo Napitupulu | 2501020102 | Persiapan Ubuntu dan lingkungan server |

## Teknologi dan Lingkungan

| Komponen | Keterangan |
|---|---|
| Sistem operasi | Ubuntu 24.04.5 LTS (mesin virtual) |
| Lingkungan virtual | Oracle VM VirtualBox |
| Web server | Apache HTTP Server (`apache2`) |
| Website | Dua halaman website dengan HTML |
| Virtual Host | `situs1.local` dan `situs2.local` |
| Sertifikat | Self-signed menggunakan OpenSSL, masa berlaku 365 hari |
| Firewall | UFW, aturan untuk SSH (22), HTTP (80), dan HTTPS (443) |
| Alat pengujian | `curl`, OpenSSL, ApacheBench (`ab`), `systemctl`, `ss`, `free`, `df`, `vmstat`, dan `htop` |
| Alamat server | `192.168.1.6/24` (sesuai dokumentasi implementasi) |

## Arsitektur dan Domain

Ubuntu dijalankan pada mesin virtual dan berfungsi sebagai server. Apache menerima permintaan dari komputer client setelah lalu lintas melewati firewall UFW. Apache kemudian memilih Virtual Host berdasarkan nama domain dan menyajikan halaman dari direktori website yang sesuai.

| Domain | Direktori website |
|---|---|
| `situs1.local` | `/var/www/situs1` |
| `situs2.local` | `/var/www/situs2` |

Pada komputer client, domain lokal dipetakan melalui file `hosts` ke alamat IP server. Pemetaan yang digunakan dalam dokumentasi:

```text
192.168.1.6 situs1.local
192.168.1.6 situs2.local
```

Apabila alamat IP server berubah, pemetaan pada file `hosts` harus disesuaikan.

## Tahapan Implementasi

Ringkasan tahapan implementasi berdasarkan Bab IV laporan:

1. **Persiapan lingkungan:** menyiapkan VirtualBox dan Ubuntu Linux serta memeriksa alamat IP server.
2. **Instalasi Apache:** memasang paket `apache2` dan `apache2-utils`, kemudian mengaktifkan dan memeriksa layanan Apache.
3. **Konfigurasi website:** membuat direktori `/var/www/situs1` dan `/var/www/situs2`, masing-masing dengan halaman `index.html` yang berbeda.
4. **Konfigurasi Virtual Host:** membuat konfigurasi `situs1.conf` dan `situs2.conf`, mengaktifkan keduanya, serta menonaktifkan konfigurasi default.
5. **Firewall dan SSH:** memasang OpenSSH Server dan mengatur UFW untuk mengizinkan OpenSSH, HTTP, dan HTTPS.
6. **Hardening Apache:** mengurangi informasi versi server, menonaktifkan directory listing, mengatur header keamanan, dan membatasi protokol TLS lama.
7. **SSL/TLS:** mengaktifkan modul SSL dan membuat sertifikat self-signed serta private key untuk masing-masing domain menggunakan OpenSSL.
8. **Integrasi client:** memetakan domain lokal pada file `hosts` komputer Windows agar mengarah ke alamat IP server.
9. **Persiapan pengujian:** memasang atau memeriksa alat pengujian dan pemantauan yang diperlukan.

## Cara Mengulang Implementasi

Langkah umum untuk mengulang implementasi pada lingkungan Ubuntu:

1. Perbarui paket sistem.
2. Pasang Apache dan Apache utilities.
3. Buat direktori website serta halaman `index.html` untuk kedua domain.
4. Siapkan konfigurasi Virtual Host pada `/etc/apache2/sites-available/`.
5. Aktifkan konfigurasi website dan periksa sintaks Apache.
6. Pasang OpenSSH Server dan atur aturan UFW untuk port yang diperlukan.
7. Aktifkan modul SSL, buat sertifikat self-signed, dan atur Virtual Host HTTPS.
8. Terapkan pengalihan HTTP ke HTTPS dan pengamanan dasar Apache.
9. Tambahkan pemetaan domain pada file `hosts` komputer client.
10. Periksa layanan dan lakukan pengujian sesuai Bab V laporan.

Skrip otomasi yang disediakan dalam folder `skrip/` merupakan bantuan untuk menyiapkan konfigurasi. Periksa isi dan sesuaikan skrip dengan kondisi server sebelum menjalankannya. Skrip bukan pengganti verifikasi langkah praktik pada laporan.

> Sertifikat self-signed dibuat untuk lingkungan pengujian lokal. Browser atau aplikasi client dapat menampilkan peringatan karena sertifikat tersebut tidak diterbitkan oleh Certificate Authority publik yang dipercaya secara bawaan.

## Ringkasan Hasil Pengujian

Hasil berikut dirangkum dari Bab V laporan akhir. Angka ApacheBench merupakan nilai yang terbaca pada dokumentasi tangkapan layar, bukan hasil pengujian ulang.

### Ketersediaan dan akses layanan

- Pemeriksaan konfigurasi Apache menggunakan `apache2ctl configtest` menghasilkan `Syntax OK`.
- Layanan Apache berjalan dengan status `active (running)`.
- Port TCP 80 dan 443 terlihat pada status `LISTEN`.
- Pengujian ping dari komputer Windows ke `situs1.local` menerima empat balasan dari `192.168.1.6` tanpa kehilangan paket.
- Permintaan HTTP menghasilkan pengalihan `301 Moved Permanently` menuju HTTPS.
- Pemeriksaan HTTPS dengan `curl -kI` pada kedua domain menghasilkan `HTTP/1.1 200 OK`.
- Kedua Virtual Host menampilkan halaman yang berbeda sesuai domainnya.

### Sertifikat TLS dan firewall

- Sertifikat self-signed untuk kedua domain dibuat menggunakan OpenSSL dengan masa berlaku 365 hari.
- Pemeriksaan melalui browser menampilkan peringatan privasi karena sertifikat tidak diterbitkan oleh CA publik yang dipercaya.
- UFW berstatus aktif, dengan kebijakan default menolak koneksi masuk dan mengizinkan koneksi keluar.
- Aturan UFW mengizinkan OpenSSH, HTTP, dan HTTPS.

### Ringkasan ApacheBench

Target pengujian: `https://situs1.local/`

| Jumlah permintaan | Konkurensi | Percobaan | Failed requests | Requests per second |
|---:|---:|---|---:|---:|
| 1.000 | 10 | Pertama | 0 | 4.848,41 |
| 1.000 | 10 | Kedua | 0 | 4.698,43 |
| 1.000 | 10 | Ketiga | 0 | 4.954,47 |
| 1.000 | 50 | Pertama | 16 | 4.519,45 |
| 1.000 | 50 | Kedua | 30 | 4.815,52 |
| 1.000 | 50 | Ketiga | 15 | 5.072,67 |
| 1.000 | 50 | Pengujian tambahan | 0 | 1.410,36 |
| 1.000 | 100 | Pertama | 418 | 1.228,46 |
| 1.000 | 100 | Kedua | 257 | 3.373,06 |
| 1.000 | 100 | Ketiga | 300 | 3.063,06 |
| 100.000 | 10 | Pengujian beban panjang | 0 | 10.597,29 |

Hasil antarpercobaan tidak sepenuhnya sama. Tiga percobaan dengan 1.000 permintaan pada konkurensi 10 tidak mencatat failed requests. Beberapa percobaan pada konkurensi 50 dan 100 mencatat permintaan gagal. Pengujian tambahan 100.000 permintaan pada konkurensi 10 mencatat 0 failed requests. Hasil ini perlu dipahami sebagai dokumentasi percobaan pada kondisi saat pengujian dilakukan, bukan nilai performa tetap.

### Pemantauan CPU, RAM, dan penyimpanan

- Pemantauan dilakukan menggunakan `free -h`, `df -h`, `vmstat`, dan `htop`.
- Dokumentasi `free -h` menunjukkan total RAM sekitar 3,8 GiB dan RAM tersedia sekitar 2,5 GiB pada saat tangkapan layar diambil.
- Dokumentasi `df -h` menunjukkan partisi yang diperiksa berkapasitas 51 GB dengan penggunaan 40%.
- Laporan tidak mencantumkan angka persentase CPU atau load average secara rinci dalam teks, sehingga nilai tersebut tidak ditambahkan di sini.

### Log dan troubleshooting

Pemeriksaan `error.log` mencatat aktivitas restart Apache, peringatan terkait sertifikat lokal, serta pesan bahwa direktori uji tidak memiliki `DirectoryIndex` dan tidak diizinkan untuk ditampilkan karena `Options -Indexes`. Respons `403 Forbidden` pada direktori uji berkaitan dengan pengamanan directory listing.

## Struktur Repository

```text
.
├── README.md
├── .gitignore
├── skrip/
│   └── web_server_kel4.sh
├── perintah/
│   └── daftar-perintah-terminal
├── konfigurasi/
│   ├── situs1.conf
│   ├── situs2.conf
│   └── security.conf
├── website/
│   ├── situs1/
│   └── situs2/
├── hasil-uji/
│   ├── status-apache.txt
│   ├── hasil-curl.txt
│   ├── hasil-benchmark.txt
│   ├── monitoring-resource.txt
│   ├── firewall-port.txt
│   ├── tls-sertifikat.txt
│   └── log-troubleshooting.txt
├── diagram/
├── screenshot/
└── dokumen/
```

Folder `website/`, `perintah/`, `diagram/`, `screenshot/`, dan `dokumen/` dilengkapi dengan berkas hasil kerja kelompok. Isi folder `hasil-uji/` merupakan ringkasan hasil yang didokumentasikan pada Bab V laporan.

## Keamanan Repository

- Jangan mengunggah private key (`.key`, `.pem`), password, token, atau informasi rahasia lainnya.
- Private key disimpan pada server dan tidak dimasukkan ke repository.
- Periksa screenshot sebelum diunggah agar tidak menampilkan kredensial.
- File konfigurasi yang dibagikan harus bebas dari data rahasia.
- Sertifikat self-signed hanya digunakan untuk kebutuhan pengujian lokal.

## Catatan Pengembangan

Berdasarkan saran pada Bab VI laporan, pengujian performa dapat diulang dengan kondisi mesin virtual yang konsisten, termasuk alokasi CPU, RAM, jaringan, jumlah permintaan, dan tingkat konkurensi. Pengujian berikutnya juga dapat mencatat response time, time per request, transfer rate, serta penggunaan CPU dan RAM untuk setiap skenario.

Untuk penggunaan publik, sertifikat self-signed sebaiknya diganti dengan sertifikat dari Certificate Authority tepercaya. Aturan firewall dan konfigurasi SSH juga perlu ditinjau secara berkala.

## Lisensi dan Penggunaan

Repository ini dibuat untuk keperluan pembelajaran dan pelaksanaan Project Akhir Mata Kuliah Sistem Operasi di lingkungan praktik atau jaringan yang telah mendapatkan izin.
