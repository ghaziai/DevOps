# LAPORAN PRAKTIKUM DEVSECOPS BAB 1

## Fondasi Teoretis dan Kerangka Kerja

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
| Nama | Muhammad Ghazi Al Ghifari |
| NIM | 3126640065 |
| Kelas | RPL Teknik Informatika B |
| Host / user | `ghazi@pens-devsecops` (Ubuntu WSL2, Docker Engine native di dalam WSL) |
| Direktori kerja | `~/workshop-devops/praktikum-01/devsecops-lab` |

## 1. Tujuan Praktikum

Praktikum ini bertujuan menetapkan *baseline* laboratorium DevSecOps, yang mencakup struktur direktori kerja, versi perangkat lunak, akses terhadap Docker Engine dan Docker Compose v2, serta mekanisme keamanan yang tersedia pada host. Baseline tersebut didokumentasikan agar percobaan pada bab-bab selanjutnya dapat direproduksi dan dibandingkan.

## 2. Dasar Teori Singkat

DevSecOps mengintegrasikan aspek keamanan ke dalam seluruh siklus hidup pengembangan perangkat lunak. Pendekatan *shift-left* melakukan pemeriksaan keamanan sedini mungkin, antara lain melalui *secure coding*, *secret scanning*, SAST, SCA, dan *threat modeling*. Pendekatan *shift-right* melengkapinya melalui pemantauan, deteksi saat *runtime*, DAST, serta evaluasi pascainsiden. Keluaran suatu perintah tidak dapat dijadikan bukti keamanan secara menyeluruh; hasil tersebut perlu ditafsirkan bersama konteks, versi, dan keterbatasan lingkungan.

## 3. Alat dan Lingkungan

| Komponen | Nilai |
|---|---|
| OS | Ubuntu 26.04.1 LTS |
| Kernel | 6.18.33.2-microsoft-standard-WSL2 |
| CPU | 8 vCPU |
| Docker Engine | 29.8.1 (API 1.56) |
| Docker Compose | 5.5.1 |
| Git / OpenSSL / cURL | 2.53.0 / 3.5.5 / 8.18.0 |
| Storage driver / cgroup | overlayfs / v2 (systemd) |
| Security options | seccomp (builtin), cgroupns |

## 4. Langkah Praktikum

1. Membuat struktur direktori `~/workshop-devops/praktikum-01/devsecops-lab/{app,policy,reports,sbom,keys}`. Direktori `keys` dan `reports` diberi izin `700`.
2. Mencatat identitas host serta versi OS, kernel, Docker, Compose, Git, OpenSSL, cURL, *storage driver*, cgroup, dan *security options* ke dalam berkas `reports/baseline-versions.txt`.
3. Membuat checksum SHA-256 dari berkas baseline (`reports/baseline-versions.sha256`) sebagai bukti integritas.
4. Menginisialisasi repositori Git dengan `.gitignore` yang mengecualikan `reports/`, `sbom/`, `keys/`, `*.env`, `*.pem`, dan `*.key`, kemudian membuat commit `e621b9c` ("chore(lab): inisialisasi baseline laboratorium DevSecOps praktikum 1").

## 5. Hasil Pengujian

| No. | Skenario | Hasil | Status |
|---|---|---|---|
| 1 | Docker Engine dan Compose v2 dapat diakses oleh user `ghazi` | Docker 29.8.1, Compose 5.5.1 | PASS |
| 2 | Baseline versi tersimpan dan integritasnya terjaga | `baseline-versions.txt` (17 baris); `sha256sum -c` dari direktori `devsecops-lab` menghasilkan OK | PASS |
| 3 | Versi perangkat sesuai dengan berkas baseline | Versi Docker, Compose, Git, OpenSSL, dan kernel sesuai dengan yang tercatat | PASS |
| 4 | *Security options* host tercatat | `seccomp,profile=builtin`, `cgroupns` | PASS |
| 5 | Riwayat Git baseline | 1 commit atas nama Muhammad Ghazi Al Ghifari | PASS |

Bukti mentah: `bukti/audit-bab1-6-20261117-0820.log` (bagian "BAB 1").

## 6. Threat Statement

Aset yang dilindungi adalah baseline versi dan konfigurasi laboratorium. Ancaman yang dihadapi adalah baseline tidak tercatat atau berubah tanpa jejak, sehingga hasil praktikum tidak dapat dibandingkan dan perubahan versi tidak terdeteksi. Kontrol yang diterapkan berupa berkas baseline, checksum, dan commit Git.

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab1-01-baseline-versi.png)

**Gambar 1.1.** Baseline versi laboratorium (reports/baseline-versions.txt).

![](images/bab1-02-checksum-git-versi.png)

**Gambar 1.2.** Riwayat Git baseline dan pemeriksaan versi perangkat lunak.


## 7. Analisis

- **Kendala dan penanganannya.** Pemeriksaan integritas dengan `sha256sum -c` sempat gagal dengan pesan "No such file or directory" karena perintah dijalankan dari direktori `workshop-devops`, sedangkan berkas checksum menyimpan jalur relatif `reports/baseline-versions.txt`. Kendala ini diidentifikasi dengan membaca pesan galat dan memeriksa jalur yang tertulis di dalam berkas checksum. Setelah perintah dijalankan dari direktori `devsecops-lab`, hasilnya `OK`, yang menunjukkan isi baseline sesuai dengan checksum-nya.
- **Risiko.** Docker Engine 29.8.1 pada host ini berjalan di dalam VM WSL2, sehingga keluaran `docker info` menggambarkan kondisi VM tersebut, bukan sistem Windows secara langsung. Selain itu, user `ghazi` merupakan anggota grup `docker`, yang secara efektif setara dengan akses root terhadap daemon.
- **Rekomendasi.** Checksum sebaiknya disimpan dengan jalur relatif terhadap direktori yang jelas, disertai dokumentasi perintah verifikasinya. Keanggotaan grup `docker` perlu dibatasi, dan versi *tool* sebaiknya dikunci (*pin*) pada bab-bab berikutnya.

## 8. Kesimpulan

Baseline laboratorium telah berhasil ditetapkan dan terdokumentasi, integritasnya terverifikasi melalui checksum SHA-256, dan baseline tersebut menjadi acuan bagi praktikum pada bab-bab berikutnya.

## 9. Referensi

Modul `bab-01.md` dan contoh laporan `cheatsheets/laporan-praktikum-bab-01-devsecops.md`. Bab 1 tidak dilengkapi cheatsheet langkah demi langkah, sehingga pelaksanaan praktikum mengacu pada modul.
