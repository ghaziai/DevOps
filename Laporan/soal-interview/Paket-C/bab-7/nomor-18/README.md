# Nomor 18 — Provisioning dan Akses Grafana

## Pertanyaan

**Demonstrasi:** Tunjukkan `grafana/provisioning/datasources/datasources.yml` dan `provider.yml`, lalu coba edit sebuah panel lewat UI. Jelaskan hasilnya dan pengaturan akses Grafana.

**Pertanyaan lanjutan:** Panel menampilkan `No data` padahal query yang sama jalan di Prometheus. Apa urutan diagnosis Anda?

## Jawaban

### Demonstrasi

| Berkas | Isi penting |
|---|---|
| `datasources.yml` | `prometheus-bab7` → `http://prometheus:9090`, `postgres-logs-bab6` → `postgres-db:5432`, keduanya `editable: false` |
| `provider.yml` | `folder: DevSecOps Lab`, `allowUiUpdates: false`, `disableDeletion: false`, `updateIntervalSeconds: 30`, `path: /var/lib/grafana/dashboards` |
| `compose.yaml` | `./grafana/provisioning` dan `./grafana/dashboards` di-mount `:ro` |

API Grafana menunjukkan kedua datasource `readOnly=True` dan dashboard `bab7-resource-monitoring` `provisioned = True` (`bab-7-overview.json`).

Hasil uji edit:

- **UI**: tombol Save membuka pesan *"This dashboard cannot be saved from the Grafana UI because it has been provisioned from another source."*
- **API**: `POST /api/dashboards/db` → **HTTP 400** `{"message":"Cannot save provisioned dashboard"}`; judul tetap `Bab 7 — Resource Monitoring`.

Pengaturan akses: Grafana hanya terikat ke `127.0.0.1:3000`; permintaan tanpa kredensial ke `/api/datasources` ditolak **HTTP 401**; kredensial admin diambil dari `.env` (`GF_SECURITY_ADMIN_USER/PASSWORD`). Perubahan dashboard dilakukan lewat berkas JSON di repositori, bukan UI.

### Pertanyaan lanjutan

1. Rentang waktu panel dan zona waktu: apakah data ada pada rentang tersebut.
2. Datasource panel: UID benar (`prometheus-bab7`) dan uji koneksi berhasil.
3. Query Inspector: kueri yang benar-benar dikirim setelah variabel dan `$__rate_interval` diganti, beserta respons mentahnya.
4. Perbedaan label atau variabel dashboard (`instance`, `job`, `name`) dibanding kueri yang diuji di Prometheus.
5. Konektivitas Grafana ke Prometheus di jaringan Compose (`http://prometheus:9090` dari container Grafana) dan log Grafana.
6. Tipe visualisasi atau transformasi yang menyembunyikan data (misalnya instant vs range).

## Screenshot (Bukti)

![Isi datasources.yml, provider.yml, dan status API](images/nomor-18a.png)

![Uji simpan via API dan akses tanpa login](images/nomor-18b.png)

![Percobaan Save di UI Grafana](images/web-grafana-save-provisioned.png)

![Daftar datasource Grafana](images/web-grafana-datasources.png)
