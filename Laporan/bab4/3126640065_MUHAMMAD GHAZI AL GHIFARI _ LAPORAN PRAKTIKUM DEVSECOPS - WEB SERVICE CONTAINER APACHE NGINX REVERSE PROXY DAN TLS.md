# LAPORAN PRAKTIKUM DEVSECOPS BAB 4

## Web Service Container Apache Nginx Reverse Proxy dan TLS

**Disusun Oleh:**  
**MUHAMMAD GHAZI AL GHIFARI**  
NIM. 3126640065  
Kelas: RPL Teknik Informatika B  

**PROGRAM STUDI SARJANA TERAPAN TEKNIK INFORMATIKA**  
**DEPARTEMEN TEKNIK INFORMATIKA DAN KOMPUTER**  
**POLITEKNIK ELEKTRONIKA NEGERI SURABAYA — 2026**

<!-- pagebreak -->

---

| Butir | Isi |
|---|---|
| Nama / NIM / Kelas | Muhammad Ghazi Al Ghifari / 3126640065 / RPL Teknik Informatika B |
| Direktori kerja | `~/workshop-devops/praktikum-04/web-stack` |
| Acuan | Modul `bab-04.md` dan `cheatsheets/bab-04-cs.md` |

## 1. Tujuan
Praktikum ini bertujuan menjalankan Apache sebagai *backend virtual host*, Flask sebagai API, dan Nginx sebagai *reverse proxy* yang dilengkapi TLS, pengalihan HTTP ke HTTPS, serta *header* keamanan.

## 2. Arsitektur yang Dikerjakan

| Layanan | Image | Network | Peran |
|---|---|---|---|
| `proxy` | `nginx:1.26-alpine`, publish `127.0.0.1:8080` dan `127.0.0.1:8443` | `web-net`, `app-net` | TLS 1.2/1.3, HTTP/2, reverse proxy |
| `apache-web` | `httpd:2.4-alpine` | `web-net` | virtual host `site-a.lab` dan `site-b.lab` |
| `flask-app` | build `./app` | `app-net` | endpoint `/health` (diakses lewat `/api/health`) |

Konfigurasi Nginx meliputi pengalihan port 80 (kode 301) ke `https://$host:8443`, *header* HSTS dan `X-Content-Type-Options: nosniff`, `client_max_body_size 2m`, *timeout* proxy 3 s / 10 s, serta penerusan *header* `X-Forwarded-*`. Sertifikat yang digunakan bersifat *self-signed* dengan `CN=site-a.lab, O=PENS Docker Lab` dan berlaku 20 Oktober 2026 hingga 20 Oktober 2027. Kunci privat dan sertifikat dikecualikan dari Git melalui `.gitignore` (`certs/`, `*.key`, `*.pem`, `logs/`).

## 3. Hasil dan Bukti

| No. | Skenario | Bukti | Status |
|---|---|---|---|
| 1 | Redirect HTTP→HTTPS | `access.log`: `HEAD / HTTP/1.1" 301` | PASS |
| 2 | Halaman melalui TLS/HTTP2 | `GET / HTTP/2.0" 200 190` berulang | PASS |
| 3 | Reverse proxy ke Flask | `GET /api/health HTTP/2.0" 200 69` | PASS |
| 4 | Sertifikat valid secara struktur | `openssl x509`: subject/issuer, masa berlaku, fingerprint SHA-256 `48:D7:40:20:…:D7:C9` | PASS |
| 5 | Layanan berhenti dengan bersih | `error.log`: `gracefully shutting down` | PASS |

Bukti mentah: `bukti/audit-bab1-6-20261117-0820.log` (bagian "BAB 4").

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab4-01-konfigurasi-web-stack-1.png)

**Gambar 4.1.** Konfigurasi stack web (bagian 1).

![](images/bab4-02-konfigurasi-web-stack-2.png)

**Gambar 4.2.** Konfigurasi dan log stack web (bagian 2).


## 4. Analisis
- **Kendala.** Port 8080 juga digunakan oleh stack Bab 3 dan dapat terpakai oleh proses lain di Windows (lihat Bab 3), sehingga port tersebut perlu dipastikan bebas sebelum stack dijalankan. Selain itu, berkas log Nginx pada *bind mount* `logs/nginx` dimiliki oleh `root`, sehingga user `ghazi` tidak dapat menyuntingnya tanpa `sudo`. Hal ini teridentifikasi melalui perintah `ls -la logs/nginx` yang menampilkan pemilik `root root`.
- **Risiko.** Sertifikat *self-signed* tidak dipercaya oleh klien, sehingga `curl` memerlukan opsi `-k` atau CA lokal. HSTS dengan `max-age=31536000` pada host `localhost` akan tersimpan di peramban dan berpotensi mengganggu layanan lain pada host yang sama. Pemisahan network `web-net` dan `app-net` telah mencegah Apache menjangkau Flask secara langsung.
- **Rekomendasi.** Menggunakan CA internal atau ACME pada lingkungan nyata, memperketat `ssl_ciphers`, menambahkan `Content-Security-Policy` dan *rate limiting*, mengunci *digest* image, serta menjalankan Nginx sebagai user non-root.

## 5. Kesimpulan
*Reverse proxy* Nginx dengan TLS dan dua *backend* (Apache dan Flask) telah berfungsi sesuai tujuan. Pengalihan HTTP ke HTTPS, akses melalui HTTP/2, dan penerusan ke API Flask terbukti melalui log akses Nginx.
