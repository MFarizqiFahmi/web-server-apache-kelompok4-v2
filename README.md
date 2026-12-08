# Web Server Linux dengan Apache dan SSL/TLS

Project Akhir Mata Kuliah Sistem Operasi (INF11106)
Program Studi Teknik Informatika, Universitas Maritim Raja Ali Haji
Dosen pengampu: Feri Irawan, S.Kom., M.Kom.

**Kelompok 4 — Project a: Server Web Linux (Apache + SSL)**

## Anggota dan pembagian tugas

| Nama | Peran / tugas |
|---|---|
| Rahma Nur Zulaika (Ketua) | _isi_ |
| Akri Enggaransyah | _isi_ |
| Putra Ali Syahbana | _isi_ |
| Raja Romero | _isi_ |
| Ramlan Leonardo Napitupulu | _isi_ |
| M. Farizqi Fahmi | _isi_ |

## Deskripsi singkat

Membangun layanan web pada Ubuntu Linux menggunakan Apache, dengan dua website berbasis virtual host (`situs1.local` dan `situs2.local`), HTTPS memakai sertifikat self-signed, pengalihan HTTP ke HTTPS, firewall UFW, dan hardening dasar. Layanan kemudian diuji dari sisi ketersediaan, sertifikat, response time, throughput, serta pemakaian CPU dan RAM.

## Teknologi dan lingkungan

| Komponen | Keterangan |
|---|---|
| Sistem operasi | Ubuntu 24.04.5 LTS (mesin virtual) |
| Web server | Apache HTTP Server (`apache2`) |
| Sertifikat | Self-signed, OpenSSL, masa berlaku 365 hari |
| Firewall | UFW (port 22, 80, 443) |
| Alat uji | curl, OpenSSL, ApacheBench (`ab`), systemctl, free, vmstat, htop |
| Alamat server | 192.168.1.6/24 (dokumentasi implementasi) |

## Struktur repositori

| Folder | Isi |
|---|---|
| `skrip/` | Skrip instalasi dan konfigurasi |
| `perintah/` | Daftar perintah terminal per langkah |
| `konfigurasi/` | Salinan konfigurasi Apache (virtual host, security.conf). **Tanpa private key** |
| `website/` | Halaman situs 1 dan situs 2 (HTML/CSS) |
| `hasil-uji/` | Keluaran pengujian (curl, openssl, ab, free, vmstat, htop, ufw, ss, log) |
| `diagram/` | Diagram arsitektur dan flowchart |
| `screenshot/` | Bukti tiap langkah implementasi dan pengujian |
| `dokumen/` | Laporan PDF, proposal, dan slide presentasi |

## Cara mengulang implementasi

Ringkasan langkah (detail lengkap ada di Bab IV laporan dan folder `perintah/`):

1. Perbarui sistem: `sudo apt update && sudo apt upgrade -y`
2. Pasang Apache: `sudo apt install apache2 apache2-utils -y`
3. Buat direktori dan `index.html` untuk `situs1` dan `situs2` di `/var/www/`
4. Buat berkas virtual host di `/etc/apache2/sites-available/`, lalu aktifkan dengan `a2ensite` dan nonaktifkan `000-default.conf`
5. Pasang OpenSSH Server, lalu atur UFW: izinkan OpenSSH, 80/tcp, dan 443/tcp
6. Aktifkan modul `ssl`, buat sertifikat self-signed dengan OpenSSL (`chmod 600` untuk private key)
7. Atur pengalihan HTTP ke HTTPS dan hardening (`ServerTokens Prod`, `ServerSignature Off`, `Options -Indexes`)
8. Periksa konfigurasi: `sudo apache2ctl configtest`, lalu muat ulang layanan
9. Di komputer client, tambahkan pemetaan `192.168.1.6 situs1.local situs2.local` pada file hosts

### Menjalankan skrip otomatis

```bash
sudo bash skrip/web_server_kelompok4.sh 1      # langkah 1 saja (1 sampai 10)
sudo bash skrip/web_server_kelompok4.sh        # semua langkah
sudo SSH_SUBNET=192.168.1.0/24 bash skrip/web_server_kelompok4.sh 7   # SSH hanya dari jaringan lokal
```

Skrip terdiri dari 10 langkah: update sistem, instal Apache, buat dua website, sertifikat TLS, virtual host, aktivasi website, firewall UFW dan SSH, hardening, domain lokal, dan pengujian. Hasil pengujian tersimpan di `~/hasil_uji`. Daftar perintah manual ada di `perintah/perintah_terminal_kelompok4.md`.

> Private key dibuat ulang di server masing-masing dan **tidak disimpan di repositori ini**.

## Ringkasan hasil pengujian

Hasil lengkap ada di Bab V laporan dan folder `hasil-uji/`. Ringkasan ApacheBench (dari Tabel 5.1 laporan, hasil terbaca dari tangkapan layar):

| Jumlah permintaan | Concurrency | Failed requests | Requests per second |
|---|---|---|---|
| 1.000 | 10 | 0 (tiga percobaan) | 4.698,43 – 4.954,47 |
| 1.000 | 50 | 15–30 (tiga percobaan) | 4.519,45 – 5.072,67 |
| 1.000 | 100 | 257–418 (tiga percobaan) | 1.228,46 – 3.373,06 |
| 1.000 | 50 | 0 (satu percobaan lain) | 1.410,36 |
| 100.000 | 10 | 0 (satu percobaan) | 10.597,29 |

Hasil antarpercobaan tidak sepenuhnya sama, sehingga angka di atas dipahami sebagai dokumentasi beberapa percobaan, bukan satu nilai performa tetap.

## Keamanan repositori

Repositori ini tidak berisi password, private key, token, atau data rahasia. Berkas `.gitignore` memblokir `*.key` dan `*.pem`.

## Lisensi dan catatan

Dibuat untuk keperluan pembelajaran di lingkungan jaringan milik sendiri.
