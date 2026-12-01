# LAPORAN PRAKTIKUM BAB 8 (Versi 2, mengikuti `alur-praktikum-bab8.html`)
## Hardening Container, Secret, Trivy, dan Private Registry

| Butir | Isi |
|---|---|
| Nama / NIM / Kelas | Muhammad Ghazi Al Ghifari / 3126640065 / RPL Teknik Informatika B |
| Tanggal | 1 Desember 2026, 14:41–14:43 WIB |
| Host / user | `ghazi@pens-devsecops` (Ubuntu WSL2, Docker Engine native di dalam WSL) |
| Direktori lab | `~/workshop-devops/praktikum-08/hardening-lab-v2` (project Compose `ghazi-hardening-v2`) |
| Laporan lama | `Laporan-Bab-08.md` (lab `hardening-lab`) **tidak diubah** dan tetap ada |
| Acuan | `alur-praktikum-bab8.html` (revisi cheatsheet November 2026), langkah A–J dan 16 kontrol |

## 1. Mengapa dibuat ulang
Pengerjaan pertama (17 November) memakai `cheatsheets/bab-08-cs.md` revisi Agustus. Alur HTML memakai revisi November yang berbeda. Lab v2 menutup selisihnya dan lab lama dibiarkan sebagai pembanding.

| Selisih | Lab lama (v1) | Lab v2 (sesuai alur) |
|---|---|---|
| Mode `secrets/`, `registry/`, `certs/`, `auth/` | 755 | **700** |
| `app_secret.txt`, `domain.key`, `htpasswd` | 644 / 600 / 600 | **444** (di direktori 700) |
| Registry | butuh `cap_add: DAC_READ_SEARCH` | **tanpa capability tambahan**; file dipasang **per file** (read-only) |
| Akses Trivy | seluruh folder proyek (`.:/workspace`) | **hanya `app/` dan `reports/`**; `secrets/` dan `registry/` tidak terlihat scanner |
| Kontrol Seccomp (no. 6) | tidak diuji | **diuji** (`Seccomp: 2`) |
| curl tanpa CA (bagian no. 13) | tidak diuji | **diuji**, exit code **60** |
| Pengunci image | tidak ada | `scanned-image-id.txt`; push **diblokir** bila ID berubah |
| Versi scanner | tidak dicatat | `trivy-version.txt` |
| Hasil pull | tidak dibandingkan | image ID hasil pull dibandingkan dengan hasil scan |
| Password curl ke registry | argumen `--user` | lewat stdin (`curl -K -`) |
| Base image | `python:3.11.16-slim` | `python:3.11.18-slim` |
| Cleanup | n/a | `stop`, **bukan** `down --volumes` (menjaga riwayat) |

## 2. Identitas dan penyesuaian

| Item | Alur HTML | Dipakai |
|---|---|---|
| Lokasi | `~/docker-lab/bab-8` | `~/workshop-devops/praktikum-08/hardening-lab-v2` (identitas pribadi; tetap di filesystem WSL, bukan `/mnt/c`) |
| Image aplikasi | `pens-web:1.0` | `ghazi-web-hardened-v2:1.0` (agar tidak menimpa image Bab 2 dan lab v1) |
| Akun registry | contoh | `ghazi-publisher`, password acak 24 karakter di `.env` (izin 600, tidak dicantumkan) |

## 3. Hasil per langkah

| Langkah | Hasil | Bukti |
|---|---|---|
| **A** Direktori | `secrets`, `registry`, `registry/certs`, `registry/auth` bermode **700** | `v2-01-build-up-verify.log` |
| **S** Tulis berkas | compose, 4 script, Dockerfile, `.env`, `.gitignore`, `.dockerignore` | `bukti/bab8-v2/config/` |
| **B** Validasi statis | `bash -n`, `py_compile`, `docker compose config --quiet` lolos | log setup |
| **C** Secret dan sertifikat | `app_secret.txt` 444, `domain.key` 444, `htpasswd` 444 (hash bcrypt), `domain.crt` 644; SAN `localhost`, `127.0.0.1`; berlaku sampai 1 Des 2027 | `stat`, `openssl x509` |
| **D** TLS Engine | `InsecureRegistryCIDRs` = `["::1/128","127.0.0.0/8"]`: push ke `localhost:5000` **bukan** bukti validasi sertifikat | `docker info` |
| **E** Build dan run | build `--pull` sukses; `app` **healthy**; JSON: `uid=10001`, `gid=10001`, `secret_mounted=true`; registry berjalan di `127.0.0.1:5000` | `v2-01` |
| **F** Negative test | **13 PASS, 0 FAIL** (tabel §4) | `v2-01`, `app-hostconfig.json`, `app-image-config.json` |
| **G** Scan dan gate | gate **PASS pada putaran pertama**; semua checksum `OK`; `trivy-version` = 0.74.0 | `v2-02`, `SHA256SUMS` |
| **H** Registry dan push | anonim HTTP 401; image ID push = ID hasil scan; setelah tag lokal dihapus dan `pull`, ID **identik**; katalog `ghazi-web-hardened-v2`, tag `1.0`, digest tercatat | `registry-*.json` |
| **I** Secret tak tertanam | `docker history`: **PASS**; filesystem image (`/app /opt /etc /usr/local`, `--network none`): **PASS** | `docker-history.txt` |
| **J** Cleanup | `docker compose stop` (bukan `down`); container, volume `registry-data`/`trivy-cache`, image, dan `reports/` tetap ada | `docker compose ps -a` |

## 4. Peta 16 kontrol

| No. | Kontrol | Bukti | Status |
|---:|---|---|---|
| 1 | User non-root | `id -u` = 10001 | PASS |
| 2 | Rootfs read-only | `touch /app/app.py` → `Read-only file system` | PASS |
| 3 | Path tulis terkontrol | `touch /tmp/allowed-write` berhasil lalu dihapus | PASS |
| 4 | Capability nol | `CapEff` = `0000000000000000` | PASS |
| 5 | NoNewPrivs | `NoNewPrivs` = 1 | PASS |
| 6 | Seccomp aktif | `Seccomp: 2` | **PASS (baru di v2)** |
| 7 | Secret terbaca, tidak di env | `/run/secrets/app_secret` terbaca; tidak ada `APP_SECRET` | PASS |
| 8 | Tanpa Docker socket | `/var/run/docker.sock` tidak ada | PASS |
| 9 | Limit memory, swap, CPU, PID | `memory`, `swap = memory`, `NanoCpus`, `PidsLimit` > 0; rootfs read-only | PASS |
| 10 | Healthcheck | `Up (healthy)`; `/health` 200 | PASS |
| 11 | Laporan scan lengkap | `trivy-image.json`, SBOM CycloneDX, config, secret, `SHA256SUMS` OK | PASS |
| 12 | Gate dan image ID | `gate-status.txt` = PASS; push cocok dengan `scanned-image-id.txt` | **PASS (baru di v2)** |
| 13 | TLS registry via curl | dengan CA lab: tervalidasi; tanpa CA: **exit 60** | **PASS (diperkuat)** |
| 14 | Registry menolak anonim | HTTP 401 | PASS |
| 15 | Distribusi identik | ID hasil pull = ID hasil scan (`sha256:ba61f8b5…`) | **PASS (baru di v2)** |
| 16 | Secret tidak tertanam | history dan filesystem image bersih | PASS |

## 5. Catatan jujur

- **Gate lulus tanpa putaran perbaikan**, berbeda dari v1 (dua kali BLOCKED). Penyebabnya perubahan base image ke `3.11.18-slim` (Debian 13.8) dan Dockerfile yang tetap memuat langkah `apt-get upgrade` dan penghapusan `setuptools/wheel/pip` hasil triase v1. Saya tidak memisahkan mana yang berpengaruh.
- **Gate hanya mengukur temuan yang sudah punya perbaikan.** Pada laporan lengkap ada **53 HIGH, 76 MEDIUM, 84 LOW, 13 UNKNOWN**, dan **tidak satu pun punya versi perbaikan**, itulah sebabnya gate PASS. Temuan itu belum ditriase satu per satu, dan hasil Trivy berubah seiring pembaruan database.
- **Aplikasi melaporkan `secret_mounted`**, sementara alur HTML menyebut `secret_ready`. `app.py` diambil dari cheatsheet lama; maknanya sama (secret terpasang), tetapi nama field berbeda.
- Peringatan `docker login`: kredensial disimpan tidak terenkripsi di `~/.docker/config.json`. Script menghapusnya lewat `trap` (`docker logout`) setelah selesai.
- Registry berstatus `Exited (2)` saat `stop` (menanggapi SIGTERM). Ini sama seperti lab v1 dan tidak menunjukkan galat.
- **Cleanup dengan `--volumes` tidak dijalankan** agar riwayat percobaan utuh. Jika dosen meminta langkah J destruktif, itu harus dilakukan sadar karena menghapus image yang sudah di-push.
- Bukan bagian alur tetapi penting: `secrets/`, `registry/` dan `.env` tidak ikut disalin ke folder bukti. Laporan hanya memuat konfigurasi, log, dan hasil scan.

## 6. Kesimpulan
Lab v2 mengikuti urutan A–J pada `alur-praktikum-bab8.html` dan memenuhi 16 kontrol, termasuk tiga yang belum ada di pengerjaan pertama (Seccomp, penguncian image ID, dan penolakan TLS tanpa CA). Image `ghazi-web-hardened-v2:1.0` terdistribusi ke registry privat dengan digest `sha256:ba61f8b5d8505cf8ce05c13a825d25d0aac2b72b6f7d42ed36c66f15379bf82e`. Stack berhenti dengan `stop`; jalankan lagi dengan `cd ~/workshop-devops/praktikum-08/hardening-lab-v2 && docker compose start`.
