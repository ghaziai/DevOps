# LAPORAN PRAKTIKUM DEVSECOPS BAB 5

## Database Service di Docker Postgresql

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
| Direktori kerja | `~/workshop-devops/praktikum-05/db-lab` |
| Acuan | Modul `bab-05.md` dan `cheatsheets/bab-05-cs.md` |

## 1. Tujuan
Praktikum ini bertujuan menjalankan PostgreSQL 16 dengan persistensi volume, menyiapkan skema dan role awal melalui `docker-entrypoint-initdb.d`, membuat akun baca-saja, melakukan pencadangan dengan `pg_dump`, serta menjalankan pgAdmin.

## 2. Arsitektur yang Dikerjakan

| Layanan | Image | Port host | Catatan |
|---|---|---|---|
| `postgres-db` | `postgres:16-alpine` | `127.0.0.1:5433→5432` | volume `db-lab_pg-data`, `PGDATA` pada subfolder, healthcheck `pg_isready`, `init/` dan `backup/` ter-mount |
| `pgadmin` | `dpage/pgadmin4:8.12` | `127.0.0.1:5050` | menunggu database `healthy` |

Kredensial database disimpan dalam berkas `.env` yang dikecualikan dari Git, dengan `.env.example` sebagai templat. Port host diatur ke 5433 agar tidak berbenturan dengan instans PostgreSQL lain.

## 3. Hasil Pengujian

| No. | Skenario | Bukti | Status |
|---|---|---|---|
| 1 | Container dan healthcheck | `db-lab-postgres-db-1` `Up (healthy)`, `pg_isready`: accepting connections | PASS |
| 2 | Data awal tersimpan di volume | `students` berisi 2 baris, termasuk NRP 3126640065 / Muhammad Ghazi Al Ghifari | PASS |
| 3 | Role least-privilege | `app_ro` ada; `SELECT count(*)` = 2 berhasil | PASS |
| 4 | Role baca-saja menolak tulis | `INSERT` oleh `app_ro` → `ERROR: permission denied for table students` | PASS |
| 5 | Backup dapat dibaca | `pg_restore -l backup/labdb.dump`: format CUSTOM, database `labdb`, PostgreSQL 16.15, 15 entri | PASS |
| 6 | Port hanya di loopback | `5432/tcp -> 127.0.0.1:5433` | PASS |

Setelah pengujian, stack dihentikan dengan `docker compose stop`. Volume `db-lab_pg-data`, berkas backup, dan container tetap dipertahankan.

Bukti mentah: `bukti/verifikasi-bab5-6-20261117-0820.log` dan `bukti/audit-bab1-6-20261117-0820.log`.

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab5-01-verifikasi-hidup-db-lab.png)

**Gambar 5.1.** Pengujian layanan db-lab: container sehat, isi tabel, daftar role, dan hak role app_ro.

![](images/bab5-02-init-role-backup.png)

**Gambar 5.2.** Skrip inisialisasi skema, role baca-saja, dan berkas backup labdb.dump.


## 4. Analisis
- **Persistensi dan keterbatasan skrip inisialisasi.** Pemeriksaan isi tabel setelah container dihentikan dan dijalankan kembali menunjukkan bahwa data awal tetap tersedia di dalam volume. Namun, skrip pada direktori `init/` hanya dieksekusi ketika volume masih kosong. Dengan demikian, perubahan skema pada `init/` tidak akan diterapkan pada volume yang sudah berisi data; perubahan tersebut perlu dilakukan melalui migrasi, bukan dengan membuat ulang volume.
- **Risiko.** Role aplikasi bawaan (`labuser`) berstatus *superuser*, sehingga aplikasi yang menggunakannya memiliki hak akses tanpa batas. Daftar role menunjukkan `labuser` memiliki atribut Superuser, Create role, Create DB, Replication, dan Bypass RLS. Selain itu, pgAdmin akan menggunakan password bawaan apabila variabel `PGADMIN_PASSWORD` tidak diisi.
- **Rekomendasi.** Memisahkan akun migrasi dan akun aplikasi (aplikasi hanya menggunakan `app_ro` atau `app_rw` dengan hak terbatas), mengisi `PGADMIN_PASSWORD` pada `.env`, mengaktifkan TLS pada koneksi database, menjadwalkan pencadangan beserta uji *restore*, serta mengunci *digest* image.

## 5. Kesimpulan
Layanan PostgreSQL dengan persistensi volume, role baca-saja, dan mekanisme pencadangan telah berfungsi dengan baik. Seluruh fungsi tersebut telah diuji secara langsung pada container yang berjalan, termasuk uji negatif yang membuktikan role `app_ro` tidak dapat menulis data.
