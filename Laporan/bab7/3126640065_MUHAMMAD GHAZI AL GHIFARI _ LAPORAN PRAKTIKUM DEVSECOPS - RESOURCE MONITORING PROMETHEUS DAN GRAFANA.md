# LAPORAN PRAKTIKUM DEVSECOPS BAB 7

## Resource Monitoring Prometheus dan Grafana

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
| Host / user | `ghazi@pens-devsecops` (Ubuntu WSL2, Docker Engine native di dalam WSL) |
| Direktori kerja | `~/workshop-devops/praktikum-07/monitoring-lab` (project Compose `ghazi-monitoring`) |
| Acuan | Modul `bab-07.md` dan `cheatsheets/bab-07-cs.md` (12 blok skrip) |

> **Batas interpretasi (sesuai cheatsheet).** Pada WSL2 dengan Docker Engine native, Node Exporter dan cAdvisor mengamati VM Linux tempat Docker Engine berjalan, bukan keseluruhan sumber daya Windows.

## 1. Tujuan
Praktikum ini bertujuan menjalankan Prometheus sebagai *scraper* dan *time-series database*, mengumpulkan metrik host (Node Exporter) dan container (cAdvisor), menyajikannya melalui Grafana, menguji *alert* menggunakan beban dan kegagalan terkontrol, serta menghubungkan Grafana dengan log PostgreSQL dari Bab 6.

## 2. Arsitektur

| Layanan | Image | Akses |
|---|---|---|
| `prometheus` | `prom/prometheus:v3.14.0` | `127.0.0.1:9090`, retensi 7 hari, rule recording dan alert |
| `grafana` | `grafana/grafana:13.1.4` | `127.0.0.1:3000`, tanpa anonim dan tanpa sign-up, datasource dan dashboard terprovisi |
| `node-exporter` | `prom/node-exporter:v1.12.1` | hanya di network internal `bab7-monitoring-net` |
| `cadvisor` | `ghcr.io/google/cadvisor:v0.60.5` (privileged) | hanya di network internal |
| `load-generator` | `alpine:3.20`, 0,5 CPU, 64 MB (profil `load`) | internal |

## 3. Hasil Pengujian (mengikuti Tabel PASS/FAIL cheatsheet)

| No. | Skenario | Bukti | Status |
|---|---|---|---|
| 1 | Validasi Compose | `docker compose config --quiet` exit 0; `bash -n` skrip OK; JSON dashboard valid | PASS |
| 2 | Unit test rule | `promtool check config`: 2 file rule, 5 recording + 5 alert; `promtool test rules`: `SUCCESS` | PASS |
| 3 | Kesiapan Prometheus | `verify-stack.sh`: `/-/ready` PASS | PASS |
| 4 | Kesiapan Grafana | `/api/health` PASS | PASS |
| 5 | Target scrape | `up` = 1 untuk `prometheus`, `node-exporter`, `cadvisor` (3 target) | PASS |
| 6 | Host metrics | CPU host 85,8% (rata-rata 5 menit, saat image sedang di-pull), memori 39,4% | PASS |
| 7 | Container metrics | `topk(5, container:cpu_usage_cores:rate1m)` memuat Grafana 0,12 core, `pmb-lab-registration-api-1` 0,064 core, dan lainnya; *working set* tertinggi adalah Grafana ≈ 183 MB | PASS |
| 8 | Dashboard | Terprovisi: folder **DevSecOps Lab**, **Bab 7 — Resource Monitoring** (uid `bab7-resource-monitoring`). Isi panel diperiksa lewat API pencarian, bukan tangkapan layar | PARSIAL |
| 9 | Load test | Setelah 150 s, `container:cpu_usage_cores:rate1m` load-generator = **0,4998** core (batas 0,5 berlaku); alert `ContainerHighCPU` **firing** | PASS |
| 10 | Negative test | Node Exporter dihentikan; setelah 100 s `up{job="node-exporter"}` = 0 dan `TargetDown` **firing** | PASS |
| 11 | Recovery | Setelah `start` dan 45 s, `up` kembali 1 dan alert `TargetDown` hilang (0 series) | PASS |
| 12 | Integrasi Bab 6 | `connect-bab6.sh` PASS; datasource PostgreSQL "Database Connection OK"; kueri via Grafana menghitung 7.577 baris `logs.fluentbit` dengan role baca-saja | PASS |

Bukti mentah: `bukti/bab7-01-validasi-start.log`, `bukti/bab7-02-perbaikan-rslave-verifikasi.log`, `bukti/bab7-03-promql-beban-negatif-bab6.log`; konfigurasi lengkap di `bukti/bab7-config/`.

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab7-01-validasi-promtool.png)

**Gambar 7.1.** Validasi konfigurasi dan aturan Prometheus dengan promtool.

![](images/bab7-02-promql-dasar.png)

**Gambar 7.2.** Kueri PromQL dasar: status target, CPU, memori, dan container teratas.

![](images/bab7-03-uji-beban.png)

**Gambar 7.3.** Uji beban load-generator 0,5 core: CPU container naik dan alert ContainerHighCPU menyala.

![](images/bab7-04-negative-test-targetdown.png)

**Gambar 7.4.** Negative test: node-exporter dihentikan, alert TargetDown menyala, lalu pulih setelah dinyalakan.

![](images/bab7-05-integrasi-log-bab6.png)

**Gambar 7.5.** Integrasi log Bab 6 ke Grafana: role baca-saja, kesehatan datasource, dan dashboard terprovisi.


## 4. Analisis
- **Kendala dan diagnosis.** Perintah `docker compose up -d` gagal menjalankan Node Exporter dengan galat `path / is mounted on / but it is not a shared or slave mount`, sementara Prometheus dan cAdvisor telah berjalan. Penyebabnya adalah opsi *mount* `rslave` pada `/:/host:ro,rslave` yang tidak didukung oleh lingkungan WSL2; kendala ini juga tercantum pada tabel *troubleshooting* cheatsheet. Perbaikan dilakukan dengan mengubah opsi tersebut menjadi `/:/host:ro` (berkas asli disimpan sebagai `compose.yaml.orig-cheatsheet`), kemudian menjalankan `docker compose up -d` kembali. Setelah perbaikan, seluruh target berstatus `UP`. Konsekuensinya, tanpa propagasi *mount*, Node Exporter memiliki visibilitas yang lebih terbatas terhadap *mount* baru pada host; pada VM WSL2 hal ini tidak memengaruhi metrik yang diuji.
- **Interpretasi metrik.** Nilai CPU host sebesar 85,8% tidak hanya berasal dari beban aplikasi lab, karena pengukuran bertepatan dengan proses penarikan image dan *startup* sejumlah container pada VM yang sama. Beban 0,5 core pada VM 8 vCPU hanya setara ±6% kapasitas host, sehingga persentase CPU container dan CPU host tidak dapat disamakan (sesuai poin cheatsheet mengenai *denominator*). Nilai `up=1` hanya membuktikan bahwa *scrape* berhasil, bukan bahwa fungsi bisnis berjalan dengan sehat.
- **Risiko keamanan dan operasional.** cAdvisor berjalan dengan `privileged: true` dan memetakan `/`, `/sys`, serta `/var/lib/docker`, sehingga visibilitasnya sangat luas; kompromi terhadap container ini setara dengan akses ke VM host. Endpoint exporter tidak dipublikasikan ke host; hanya port 9090 dan 3000 yang dibuka pada *loopback*. Datasource PostgreSQL menggunakan `sslmode: disable`, sehingga lalu lintas log pada jaringan lab tidak terenkripsi. Grafana menggunakan satu akun admin dengan kredensial acak yang disimpan pada `.env` (izin 600, tidak masuk Git).
- **Rekomendasi untuk lingkungan menyerupai produksi.** Menghindari mode `privileged` pada cAdvisor atau mengurangi *capability* berdasarkan hasil pengujian, menerapkan TLS dan autentikasi di depan Prometheus dan Grafana, menggunakan SSO serta role non-admin pada Grafana, mengunci *digest* image, mengirim *alert* ke Alertmanager yang dilengkapi *runbook*, serta membatasi *cardinality* label container.
- **Jawaban latihan evaluasi.** *Counter* seperti `node_cpu_seconds_total` nilainya selalu bertambah, sehingga nilai mentahnya tidak menggambarkan laju; fungsi `rate()` mengubahnya menjadi laju per detik yang tetap akurat meskipun proses dimulai ulang. Model *scrape* (*pull*) memungkinkan Prometheus mendeteksi target yang mati (`up=0`) tanpa bergantung pada target untuk mengirimkan data.

## 5. Kesimpulan
*Stack monitoring* berjalan sesuai cheatsheet dengan satu penyesuaian platform (opsi `rslave`). Ketiga target berstatus `UP`, *alert* beban dan *target-down* terbukti berubah status lalu pulih, dan Grafana berhasil membaca log PMB Bab 6 melalui role baca-saja. Tampilan *dashboard* Grafana tidak didokumentasikan dalam bentuk tangkapan layar dan dapat ditunjukkan secara langsung saat demonstrasi. Setelah pengujian, *stack* dihentikan dengan `docker compose stop`; volume `ghazi-monitoring_prom-data`, `ghazi-monitoring_grafana-data`, dan container tetap dipertahankan.
