# LAPORAN PRAKTIKUM DEVSECOPS BAB 3

## Docker Network Volume dan Compose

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
| Direktori kerja | `~/workshop-devops/praktikum-03/docker-lab` |
| Acuan | Modul `bab-03.md` dan `cheatsheets/bab-03-cs.md` |

## 1. Tujuan
Praktikum ini bertujuan membangun *stack* tiga layanan (web, app, dan db) yang menggunakan dua network terpisah, *named volume*, *bind mount*, dan *tmpfs*, serta membuktikan persistensi dan pencadangan data.

## 2. Arsitektur yang Dikerjakan

| Layanan | Image | Network | Penyimpanan | Hardening |
|---|---|---|---|---|
| `web` | `nginx:1.26-alpine`, publish `127.0.0.1:8080:80` | `frontend` | bind mount `html/` dan `nginx.conf` (read-only) | `read_only: true`, tmpfs `/var/cache/nginx` dan `/var/run` |
| `app` | build `./app` (Flask + psycopg2, `python:3.12-alpine`) | `frontend`, `backend` | – | menjalankan proses sebagai `USER 10001:10001` |
| `db` | `postgres:16-alpine` | `backend` saja | volume `pg-data` | healthcheck `pg_isready`; app menunggu `service_healthy` |

Nginx meneruskan permintaan `/api/` ke `app:5000`. Database tidak memiliki port yang dipublikasikan ke host dan hanya dapat dijangkau melalui network `backend`.

## 3. Hasil dan Bukti

| No. | Skenario | Bukti | Status |
|---|---|---|---|
| 1 | Network `frontend` dan `backend` terbentuk | `docker-lab_frontend`, `docker-lab_backend`, driver bridge | PASS |
| 2 | Volume bernama ada | `docker-lab_pg-data` (dibuat 2026-10-20 18:40:36) dan `data-vol` | PASS |
| 3 | Root filesystem web read-only dan tmpfs terpasang | `ReadonlyRootfs=true`, tmpfs `/var/cache/nginx`, `/var/run` | PASS |
| 4 | Backup volume tersimpan | `data-vol-backup.tar.gz` (187 B) berisi `log.txt` dengan cap waktu 20 Okt 2026 | PASS |

Setelah pengujian, container `docker-lab-web-1`, `docker-lab-app-1`, dan `docker-lab-db-1` dihentikan tanpa menghapus volume maupun data, sehingga hasil praktikum tetap dapat ditunjukkan.

Bukti mentah: `bukti/audit-bab1-6-20261117-0820.log` (bagian "BAB 3").

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab3-01-stack-docker-lab.png)

**Gambar 3.1.** Konfigurasi dan objek Docker stack docker-lab (network, volume, hardening, backup).


## 4. Analisis
- **Kendala.** Stack Bab 3 dan Bab 4 sama-sama menggunakan port `127.0.0.1:8080`. Port tersebut juga dapat digunakan oleh proses lain di Windows; pemeriksaan dengan `Get-NetTCPConnection -LocalPort 8080` menunjukkan proses `python.exe -m http.server 8080`. Oleh karena itu, hanya satu stack yang dijalankan pada satu waktu, dan port 8080 perlu dipastikan tidak digunakan proses lain sebelum stack dijalankan.
- **Risiko.** Berkas `compose.yaml` Bab 3 mencantumkan kredensial database (`labuser` beserta password lab) secara langsung. Kelemahan ini diperbaiki pada Bab 5 dengan memindahkan kredensial ke berkas `.env`. Selain itu, kedua network belum dikonfigurasi `internal: true`, sehingga container `db` masih dapat mengakses internet.
- **Rekomendasi.** Memindahkan kredensial ke `.env` atau Docker secrets, mengonfigurasi network `backend` sebagai `internal: true`, mengunci *digest* image, dan menggunakan port yang berbeda untuk setiap bab.

## 5. Kesimpulan
Topologi dua network, *named volume*, *bind mount* read-only, *tmpfs*, dan pencadangan volume telah berhasil dibangun dan didokumentasikan. Database terisolasi pada network `backend`, sedangkan layanan web berjalan dengan *root filesystem* read-only.
