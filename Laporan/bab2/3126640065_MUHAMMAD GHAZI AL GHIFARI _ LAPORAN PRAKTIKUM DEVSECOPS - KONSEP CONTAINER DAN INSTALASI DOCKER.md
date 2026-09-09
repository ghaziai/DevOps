# LAPORAN PRAKTIKUM DEVSECOPS BAB 2

## Konsep Container dan Instalasi Docker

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
| Host / user | `ghazi@pens-devsecops` |
| Direktori kerja | `~/workshop-devops/praktikum-02/docker-lab/custom-web` |

## 1. Tujuan
Praktikum ini bertujuan memahami container sebagai proses yang terisolasi melalui mekanisme *namespace* dan *cgroup*, memastikan Docker Engine berfungsi dengan baik, membangun image secara mandiri, serta menguji pembatasan memori pada container.

## 2. Hasil dan Bukti

| No. | Skenario | Bukti | Status |
|---|---|---|---|
| 1 | Docker Engine aktif, cgroup v2, seccomp builtin | `docker info`: `cgroup=2`, `seccomp,profile=builtin` | PASS |
| 2 | Image kustom dibangun | `pens-web:1.0`, id `sha256:bbdc5801d96e…`, 72,2 MB, dibuat 2026-10-20 18:40 | PASS |
| 3 | Dockerfile memakai base image ber-tag spesifik | `FROM nginx:1.26-alpine`, label maintainer `ghazi@student.pens.ac.id` | PASS |
| 4 | `.dockerignore` mengecualikan `.git`, `*.md`, `reports/` | Isi berkas | PASS |
| 5 | Batas memori container diuji | Container `uji-mem` (`nginx:alpine`) dibuat dengan `--memory 128m`; `HostConfig.Memory=134217728`, `OOMKilled=false`, exit 0 | PASS |

Bukti mentah: `bukti/audit-bab1-6-20261117-0820.log` (bagian "BAB 2"). Riwayat perintah yang digunakan tercatat pada `~/.bash_history` di WSL, antara lain `docker run -d --name uji-mem --memory 128m nginx:alpine`, `docker stats --no-stream uji-mem`, dan `docker info`.

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab2-01-dockerfile-image-uji-mem.png)

**Gambar 2.1.** Dockerfile dan .dockerignore, metadata image pens-web:1.0, dan batas memori container uji-mem.

![](images/bab2-02-riwayat-perintah.png)

**Gambar 2.2.** Riwayat perintah Docker yang dijalankan pada Bab 2 (dari history shell WSL).


## 3. Analisis
- **Temuan.** Berdasarkan isi Dockerfile, image `pens-web:1.0` belum memiliki instruksi `USER` maupun `HEALTHCHECK`. Akibatnya, proses *master* nginx berjalan sebagai root di dalam container dan Docker tidak dapat menilai kondisi kesehatan layanan.
- **Risiko.** Container berbagi kernel dengan host, dalam hal ini kernel VM WSL2. Anggota grup `docker` secara efektif memiliki hak setara root terhadap daemon. Tanpa pembatasan memori, satu container dapat menghabiskan memori VM; pengujian pada container `uji-mem` menunjukkan bahwa batas 128 MB telah diterapkan dengan benar.
- **Rekomendasi untuk lingkungan menyerupai produksi.** Menambahkan instruksi `USER` non-root atau menggunakan image `nginx-unprivileged`, menambahkan `HEALTHCHECK`, mengunci *digest* image, menerapkan *root filesystem* `read_only`, membatasi CPU dan memori, serta mengaktifkan `no-new-privileges`.

## 4. Kesimpulan
Docker Engine berfungsi dengan baik dan proses pembangunan image berhasil dilakukan. Pembatasan memori container telah terbukti berjalan sesuai konfigurasi. Image `pens-web:1.0` dan container `uji-mem` disimpan sebagai bukti hasil praktikum.

Catatan: Bab 2 tidak dilengkapi cheatsheet, sehingga pelaksanaan praktikum mengacu pada modul `bab-02.md`.
