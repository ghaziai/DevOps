# LAPORAN PRAKTIKUM DEVSECOPS BAB 8

## Container Hardening Trivy dan Private Registry

**Disusun Oleh:**  
**MUHAMMAD GHAZI AL GHIFARI**  
NIM. 3126640065  
Kelas: RPL Teknik Informatika B  

**PROGRAM STUDI SARJANA TERAPAN TEKNIK INFORMATIKA**  
**DEPARTEMEN TEKNIK INFORMATIKA DAN KOMPUTER**  
**POLITEKNIK ELEKTRONIKA NEGERI SURABAYA — 2026**

<!-- pagebreak -->

---

| | |
|---|---|
| **Nama** | Muhammad Ghazi Al Ghifari |
| **NIM** | 3126640065 |
| **Kelas** | RPL Teknik Informatika B |
| **Mata kuliah** | DevOps (DevSecOps terintegrasi), D4 Teknik Informatika PENS |
| **Lingkungan** | Windows 11, Ubuntu WSL 2 (`ghazi@pens-devsecops`), Docker Engine 29.8.1 native di dalam WSL, Compose 5.5.1 |
| **Direktori lab** | `~/workshop-devops/praktikum-08/hardening-lab-v2` (project Compose `ghazi-hardening-v2`) |
| **Acuan** | `bab-08.md` dan `alur-praktikum-bab8.html` (langkah A–J, 16 kontrol) |

---

## 1. Tujuan
1. Menjalankan aplikasi Flask dengan runtime yang diperkeras: non-root, rootfs read-only, `cap_drop: ALL`, `no-new-privileges`, seccomp, batas sumber daya, dan secret sebagai file.
2. Memindai image dengan Trivy (kerentanan, secret, misconfiguration, SBOM) dan menjadikan hasilnya *security gate*.
3. Mempromosikan image ke registry privat (TLS dan autentikasi) hanya jika gate lulus dan image yang dikirim sama dengan yang dipindai.
4. Membuktikan setiap kontrol dengan uji negatif, bukan hanya konfigurasi.

## 2. Identitas dan penyesuaian

| Item | Alur praktikum | Yang dipakai |
|---|---|---|
| Lokasi kerja | `~/docker-lab/bab-8` | `~/workshop-devops/praktikum-08/hardening-lab-v2` (di filesystem WSL, bukan `/mnt/c`) |
| Image | `pens-web:1.0` | `ghazi-web-hardened-v2:1.0` |
| Project Compose | default | `ghazi-hardening-v2` |
| Akun registry | contoh | `ghazi-publisher`, password acak 24 karakter di `.env` (izin 600, tidak dicantumkan) |
| Base image | `python:3.11.18-slim`, `registry:3.1.1`, `aquasec/trivy:0.74.0` | sama |

## 3. Langkah dan hasil

### A. Siapkan direktori
```bash
mkdir -p app secrets registry/certs registry/auth scripts reports
chmod 700 secrets registry registry/certs registry/auth
```
**Hasil:** keempat direktori bermode **700**. Tujuannya mengunci direktori sebelum ada secret apa pun, agar akun lain di komputer yang sama tidak bisa menelusurinya.

### S dan B. Tulis berkas, lalu validasi statis
Berkas: `compose.yaml`, empat script (`generate-registry-assets.sh`, `scan-image.sh`, `push-registry.sh`, `verify-hardening.sh`), `app/app.py`, `app/Dockerfile` (multi-stage, UID 10001), `.env`, `.gitignore`, `.dockerignore`.
```bash
chmod +x scripts/*.sh
for f in scripts/*.sh; do bash -n "$f"; done
python3 -m py_compile app/app.py
docker compose config --quiet
```
**Hasil:** tidak ada galat, semua selesai dengan exit code 0.

### C. Secret, sertifikat TLS, dan akun registry
```bash
openssl rand -hex 32 > secrets/app_secret.txt && chmod 444 secrets/app_secret.txt
./scripts/generate-registry-assets.sh
stat -c '%a %n' secrets secrets/app_secret.txt registry/certs/* registry/auth/*
openssl x509 -in registry/certs/domain.crt -noout -dates -ext subjectAltName
```
**Hasil:**

| Berkas | Mode |
|---|---|
| `secrets/` | 700 |
| `secrets/app_secret.txt` | 444 |
| `registry/certs/domain.crt` | 644 |
| `registry/certs/domain.key` | 444 |
| `registry/auth/htpasswd` | 444 (hash bcrypt) |

SAN sertifikat memuat `localhost` dan `127.0.0.1`, berlaku 1 Desember 2026 sampai 1 Desember 2027. Berkas 0444 dapat dibaca proses registry yang berjalan tanpa capability DAC, sedangkan keamanan di host dijaga direktori induk bermode 700.

### D. Batas validasi TLS Docker Engine
```bash
docker info --format '{{json .RegistryConfig.InsecureRegistryCIDRs}}'
```
**Hasil:** `["::1/128","127.0.0.0/8"]`. Docker menganggap `localhost` sebagai *insecure registry*, sehingga `docker push` ke `localhost:5000` **bukan** bukti sertifikat valid. Bukti TLS yang sebenarnya diambil dengan `curl` pada langkah F.

### E. Build dan jalankan runtime yang diperkeras
```bash
docker compose build --pull app
docker compose up -d app registry
docker compose ps
curl -fsS http://127.0.0.1:8088/ | python3 -m json.tool
```
**Hasil:** `app` berstatus `Up (healthy)`, registry berjalan di `127.0.0.1:5000`, dan aplikasi menjawab `uid: 10001`, `gid: 10001`, `secret_mounted: true`. Kedua port hanya diikat ke `127.0.0.1`.

### F. Negative test hardening
```bash
./scripts/verify-hardening.sh
```
**Hasil: 13 PASS, 0 FAIL.**

| No. | Kontrol | Bukti |
|---:|---|---|
| 1 | User non-root | `id -u` = 10001 |
| 2 | Rootfs read-only | `touch /app/app.py` → `Read-only file system` |
| 3 | Path tulis terkontrol | `touch /tmp/allowed-write` berhasil lalu dihapus |
| 4 | Capability nol | `CapEff` = `0000000000000000` |
| 5 | NoNewPrivs | bernilai 1 |
| 6 | Seccomp | `Seccomp: 2` |
| 7 | Secret sebagai file | `/run/secrets/app_secret` terbaca, tidak ada variabel `APP_SECRET` |
| 8 | Tanpa Docker socket | `/var/run/docker.sock` tidak ada |
| 9 | Limit resource | memory, swap, CPU, PID aktif dan rootfs read-only |
| 10 | Healthcheck | `/health` HTTP 200 |
| 13 | TLS registry | dengan CA lab tervalidasi; **tanpa CA, curl berhenti dengan exit 60** |
| 14 | Registry menolak anonim | HTTP **401** |

Bukti tambahan: `app-hostconfig.json` dan `app-image-config.json`.

### G. Pindai image dan security gate
```bash
./scripts/scan-image.sh
cat reports/gate-status.txt reports/trivy-version.txt reports/scanned-image-id.txt
sha256sum --check reports/SHA256SUMS
```
**Hasil:** `gate-status.txt` = **PASS**, Trivy `0.74.0`, image ID `sha256:ba61f8b5d8505cf8ce05c13a825d25d0aac2b72b6f7d42ed36c66f15379bf82e`, dan semua checksum `OK`. Scanner hanya diberi akses ke `app/` dan `reports/`, sehingga `secrets/` dan kunci registry tidak terlihat olehnya.

Berkas hasil: `trivy-image.json`, `trivy-gate.txt`, `trivy-config.txt`, `trivy-secret.txt`, `ghazi-web-hardened-v2-1.0.cdx.json` (SBOM CycloneDX), `scanned-image-id.txt`, `trivy-version.txt`, `SHA256SUMS`. Pemindaian Dockerfile menemukan 0 misconfiguration.

### H. Registry privat: uji dan distribusi
```bash
curl -s -o /dev/null -w 'HTTP %{http_code}\n' --cacert registry/certs/domain.crt https://localhost:5000/v2/
./scripts/push-registry.sh
```
**Hasil:**
- Akses anonim: **HTTP 401**.
- Image ID saat push **sama** dengan hasil scan (jika berbeda, push diblokir).
- Tag lokal dihapus, lalu `docker pull`: image ID hasil pull **identik** dengan image yang dipindai.
- Katalog: `{"repositories":["ghazi-web-hardened-v2"]}`, tag `["1.0"]`, digest `sha256:ba61f8b5…`.
- `docker logout` dijalankan otomatis oleh `trap`, termasuk bila script berhenti di tengah jalan.

### I. Buktikan secret tidak masuk image
```bash
docker history --no-trunc ghazi-web-hardened-v2:1.0 > reports/docker-history.txt
grep -qF -f secrets/app_secret.txt reports/docker-history.txt && echo FAIL || echo PASS
docker run --rm -i --network none --entrypoint sh ghazi-web-hardened-v2:1.0 \
  -c 'read -r s; grep -rqsF -- "$s" /app /opt /etc /usr/local && echo FAIL || echo PASS' < secrets/app_secret.txt
```
**Hasil:** `history: PASS` dan `filesystem: PASS`. Nilai secret dikirim lewat stdin supaya tidak muncul di argumen proses.

### J. Penutup lingkungan
```bash
docker compose stop app registry
```
**Hasil:** container berhenti. Volume `ghazi-hardening-v2_registry-data` dan `_trivy-cache`, image, serta isi `reports/` **dipertahankan** sebagai bukti. Perintah `down --volumes` sengaja tidak dijalankan.

## 4. Ringkasan 16 kontrol

| No. | Kontrol | Status |
|---:|---|:--:|
| 1 | User non-root | PASS |
| 2 | Rootfs read-only | PASS |
| 3 | Path tulis terkontrol | PASS |
| 4 | Capability nol | PASS |
| 5 | NoNewPrivs | PASS |
| 6 | Seccomp aktif | PASS |
| 7 | Secret terbaca, tidak di env | PASS |
| 8 | Tanpa Docker socket | PASS |
| 9 | Limit memory, swap, CPU, PID | PASS |
| 10 | Healthcheck | PASS |
| 11 | Laporan scan lengkap | PASS |
| 12 | Security gate dan image ID | PASS |
| 13 | TLS registry via curl | PASS |
| 14 | Registry menolak anonim | PASS |
| 15 | Distribusi identik | PASS |
| 16 | Secret tidak tertanam | PASS |

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab8-01-direktori-mode-700-444.png)

**Gambar 8.1.** Langkah A dan C: mode direktori 700 dan berkas rahasia 444.

![](images/bab8-02-build-runtime.png)

**Gambar 8.2.** Langkah E: status container dan respons aplikasi (uid/gid 10001).

![](images/bab8-03-negative-test.png)

**Gambar 8.3.** Langkah F: negative test hardening (13 kontrol PASS).

![](images/bab8-04-scan-gate.png)

**Gambar 8.4.** Langkah G: security gate PASS, versi Trivy, image ID, dan checksum laporan.

![](images/bab8-05-push-registry.png)

**Gambar 8.5.** Langkah H: akses anonim 401, image ID sama dengan hasil scan, push, pull, katalog, tag, dan digest.

![](images/bab8-06-secret-tidak-tertanam.png)

**Gambar 8.6.** Langkah I: secret tidak ditemukan pada docker history maupun filesystem image.


## 5. Analisis
- **Hardening harus dibuktikan melalui pengujian.** Setiap kontrol dibuktikan dengan percobaan yang sengaja melanggarnya, seperti menulis ke *root filesystem*, mengakses registry tanpa login, dan menjalankan `curl` tanpa CA, bukan hanya dengan membaca konfigurasi.
- **Security gate bukan jaminan keamanan.** Gate hanya memblokir temuan HIGH dan CRITICAL yang telah memiliki versi perbaikan (`--ignore-unfixed`). Pada praktikum ini jumlahnya nol, sehingga gate dinyatakan lulus. Namun, laporan lengkap masih memuat **53 HIGH, 76 MEDIUM, 84 LOW, dan 13 UNKNOWN** yang belum memiliki perbaikan dan belum ditriase satu per satu. Pada lingkungan produksi, setiap temuan memerlukan keputusan berupa mitigasi, penerimaan risiko, atau penggantian *base image*. Hasil pemindaian Trivy juga dapat berubah seiring pembaruan basis data kerentanan.
- **Penguncian image ID.** Melalui berkas `scanned-image-id.txt`, image yang dikirim ke registry dipastikan merupakan image yang telah dipindai, bukan hasil *build* lain dengan *tag* yang sama.
- **Pengelolaan secret.** Secret disuntikkan sebagai berkas (`/run/secrets`) dan tidak terdapat pada variabel lingkungan maupun *layer* image. Kekurangannya, berkas secret di host masih berupa berkas berizin 444 di dalam direktori 700, dan `.env` masih berupa teks biasa; pada lingkungan produksi diperlukan *secret manager*.
- **Registry.** Registry menggunakan TLS dengan sertifikat *self-signed* dan autentikasi htpasswd, serta hanya dapat diakses melalui *loopback*. Kekurangannya, registry menggunakan satu akun bersama tanpa otorisasi per repositori, dan fitur penghapusan melalui API dinonaktifkan.
- **Kredensial login.** `docker login` menyimpan kredensial tanpa enkripsi pada `~/.docker/config.json`; oleh karena itu, skrip menghapusnya dengan `docker logout` setelah proses selesai.

## 6. Kesimpulan
Seluruh 16 kontrol pada alur praktikum Bab 8 terpenuhi. Image `ghazi-web-hardened-v2:1.0` lulus *security gate*, berhasil didistribusikan ke registry privat dengan *digest* `sha256:ba61f8b5d8505cf8ce05c13a825d25d0aac2b72b6f7d42ed36c66f15379bf82e`, dan terbukti tidak memuat secret. Temuan kerentanan yang belum memiliki perbaikan belum ditriase dan menjadi pekerjaan lanjutan. Seluruh hasil praktikum dipertahankan, dan *stack* dapat dijalankan kembali dengan perintah berikut:

```bash
cd ~/workshop-devops/praktikum-08/hardening-lab-v2 && docker compose start
```

## Lampiran: lokasi bukti
- Laporan rinci: `Tahap-2/Laporan-Bab-08-v2.md`
- Bukti mentah: `Tahap-2/bukti/bab8-v2/reports/` (log `v2-01-*.log` dan `v2-02-*.log`, hasil Trivy, SBOM, registry) dan `bukti/bab8-v2/config/` (compose, script, Dockerfile)
- Lab asli di WSL: `~/workshop-devops/praktikum-08/hardening-lab-v2`
