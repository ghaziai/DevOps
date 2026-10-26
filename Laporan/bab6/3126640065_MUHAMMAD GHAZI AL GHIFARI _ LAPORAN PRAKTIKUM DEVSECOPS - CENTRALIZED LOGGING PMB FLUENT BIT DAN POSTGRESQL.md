# LAPORAN PRAKTIKUM DEVSECOPS BAB 6

## Centralized Logging PMB Fluent Bit dan Postgresql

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
| Direktori kerja | `~/pmb-devsecops-lab` (source dari arsip `PMB_DevSecOps_Lab_Bab06_v1.0.0.zip`, versi 1.0.0) |
| Acuan | Modul `bab-06.md`, `cheatsheets/bab-06-cs.md`, dan `docs/SCENARIO.md` pada arsip |

## 1. Tujuan
Praktikum ini bertujuan mengumpulkan log seluruh layanan ke PostgreSQL melalui Fluent Bit, kemudian memanfaatkan log terpusat tersebut untuk menyelidiki kegagalan proses pendaftaran PMB berdasarkan bukti, bukan dugaan dari status container. Praktikum dilaksanakan dalam tiga tahap skenario: A (kondisi normal), B (injeksi kegagalan), dan C (pemulihan).

## 2. Arsitektur

| Service | Fungsi | Network |
|---|---|---|
| `registration-api` | API pendaftaran (Flask/gunicorn), host `127.0.0.1:8080` | `app-net`, `edge-net` |
| `auth-service` | login sintetis | `app-net` |
| `verification-worker` | memverifikasi pendaftaran, retry, timeout | `app-net` |
| `app-db` | PostgreSQL transaksi | `app-net` |
| `fluent-bit` (4.2.8) | menerima log Docker (fluentd driver, `127.0.0.1:24224`), menulis ke `log-db` | `logging-net` |
| `log-db` | PostgreSQL centralized log, tabel `logs.fluentbit` (`tag`, `time`, `data` JSONB) | `logging-net` |

## 3. Hasil Pengujian

| No. | Skenario | Bukti | Status |
|---|---|---|---|
| 1 | Semua service sehat | `app-db`, `auth-service`, `log-db`, `registration-api` berstatus `healthy`; `fluent-bit` dan `verification-worker` berstatus `Up` | PASS |
| 2 | Tahap A: pendaftaran normal selesai | `registration-status.txt`: status `VERIFIED`, `attempt=1` | PASS |
| 3 | Tahap B: injeksi `timeout` | Pendaftaran `57d328f2…` berakhir `FAILED`, `attempt=3`, `failure_code=VERIFY-TIMEOUT` | PASS |
| 4 | Rekonstruksi dari log | `incident-analysis.txt`: `verification_retry` (2×) lalu `dependency_timeout` (11:57:01–11:57:03), `request_id` yang sama dengan baris di `registrations` | PASS |
| 5 | Tahap C: pemulihan | Pendaftaran berikutnya (`311749e2…`, `87a5ea44…`, `2340acb0…`) kembali `VERIFIED` | PASS |
| 6 | Pipeline log tanpa galat | Metrik Fluent Bit: output `pgsql` `errors=0`, `retries=0`, `dropped_records=0` | PASS |
| 7 | Isi `log-db` | 7.401 baris: `registration-api` 4.926, `auth-service` 2.444, `verification-worker` 23, *one-off run* 8 | PASS |
| 8 | Rekapitulasi status pendaftaran | `VERIFIED` 5, `FAILED` 2 | PASS |
| 9 | Rekapitulasi event insiden | `registration_submitted` 6, `verification_completed` 4, `verification_retry` 6, `dependency_timeout` 2 | PASS |
| 10 | Akses API dari host | Dari dalam container `registration-api`: `{"service":"registration-api","status":"ok"}`. Dari host, portal diakses melalui `127.0.0.1:8081` (`PMB_PORT=8081`) karena port 8080 digunakan proses Windows `http.server` (lihat Analisis) | PASS |

Bukti mentah: `bukti/bab6-*` (salinan `reports/` dari lab), `bukti/audit-bab1-6-20261117-0820.log`, `bukti/verifikasi-bab5-6-20261117-0820.log`.

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab6-01-status-layanan-pmb.png)

**Gambar 6.1.** Status enam layanan PMB (app-db, auth-service, fluent-bit, log-db, registration-api, verification-worker).

![](images/bab6-02-status-registrasi.png)

**Gambar 6.2.** Status transaksi pendaftaran: VERIFIED dan FAILED (VERIFY-TIMEOUT) pada tabel registrations.

![](images/bab6-03-analisis-insiden.png)

**Gambar 6.3.** Analisis insiden dari log terpusat (kueri incident-analysis.sql).

![](images/bab6-04-verifikasi-hidup-pmb.png)

**Gambar 6.4.** Pengujian layanan PMB: status layanan, jumlah log per tag, dan event.

![](images/bab6-05-checksum-konfigurasi.png)

**Gambar 6.5.** Checksum SHA-256 konfigurasi PMB yang diuji.


## 4. Analisis
- **Kendala dan diagnosis.** Setelah Docker dijalankan ulang, container `registration-api` sempat berstatus `Exited (128)`. Log container hanya memuat pesan gunicorn `Read-only file system: '/home/appuser/.gunicorn'`, yang menandakan *control server* gunicorn tidak dapat menulis karena *root filesystem* bersifat read-only, sementara aplikasi tetap melayani permintaan. Pemeriksaan dengan `docker inspect` menunjukkan bahwa container hanya tersambung ke `pmb-lab_app-net` (network `internal: true`) dan tidak tersambung ke `edge-net`, sehingga port host tidak pernah dipublikasikan. Masalah ini diatasi dengan `docker compose up -d --no-build registration-api`, yang membuat ulang container berdasarkan `compose.yaml` yang telah memuat `edge-net` tanpa menghapus volume maupun log. Selain itu, port `127.0.0.1:8080` pada host digunakan oleh proses Windows `python -m http.server 8080`, sehingga port portal dipindahkan ke 8081 melalui variabel `PMB_PORT=8081`.
- **Perbedaan dengan arsip asli.** Perintah `sha256sum -c MANIFEST.sha256` menandai `compose.yaml` dan `fluent-bit/fluent-bit.conf` berbeda dari manifes. Pada `compose.yaml`, perbandingan dengan `compose.yaml.orig` menunjukkan penambahan network `edge-net` pada dua service beserta definisinya pada bagian `networks` (selisih 3 baris). Perubahan pada `fluent-bit.conf` tidak dapat diuraikan karena salinan aslinya tidak tersimpan di folder kerja, sehingga perlu dibandingkan langsung dengan isi arsip zip.
- **Risiko.** Log memuat `request_id` dan identitas pendaftar sintetis; pada sistem nyata, data tersebut harus disamarkan dan akses ke `log-db` dibatasi berdasarkan peran. Fluent Bit menggunakan kredensial dengan hak tulis ke `log-db` yang disimpan pada `.env` (tidak masuk Git). Koneksi Fluent Bit ke PostgreSQL juga belum menggunakan TLS.
- **Rekomendasi.** Menerapkan retensi dan partisi pada tabel `logs.fluentbit`, menambahkan indeks pada kolom `time`, membuat peringatan otomatis untuk event `dependency_timeout`, serta menyediakan direktori tulis (*tmpfs*) bagi gunicorn agar galat read-only tidak muncul.

## 5. Kesimpulan
Skenario insiden PMB berhasil dijalankan secara menyeluruh (*end-to-end*): kegagalan verifikasi dibuktikan melalui log terpusat, bukan melalui status container, kemudian layanan berhasil dipulihkan. Seluruh container, volume (`pmb-lab_app-db-data`, `pmb-lab_log-db-data`, `pmb-lab_fluent-bit-buffer`), dan log dipertahankan sebagai bukti praktikum.
