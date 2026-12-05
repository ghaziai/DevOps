# Nomor 17 — Negative Test `TargetDown`

## Pertanyaan

**Demonstrasi:** Jalankan `docker compose stop node-exporter`, periksa `ALERTS{alertname="TargetDown"}` sebelum dan sesudah 75 detik, lalu `docker compose start node-exporter`. Jelaskan perubahan status alert.

**Pertanyaan lanjutan:** Bagian mana dari alerting yang belum terbukti oleh pengujian ini?

## Jawaban

### Demonstrasi

Aturan: `expr: up == 0`, `for: 1m`.

| Waktu (UTC) | Kondisi | `up{job="node-exporter"}` | `ALERTS` TargetDown |
|---|---|---|---|
| Sebelum | node-exporter berjalan | 1 | tidak ada (series = 0) |
| 16:06:53 | `docker compose stop node-exporter` | — | — |
| 16:07:28 (+35 s) | scrape gagal | 0 | **pending** |
| 16:08:28 (+95 s) | kondisi bertahan lebih dari `for: 1m` | 0 | **firing** (`activeAt` 16:07:16) |
| 16:14:08 | `docker compose start node-exporter` | — | — |
| 16:14:48 (+40 s) | scrape pulih | 1 | hilang (series = 0) |

Halaman Targets menampilkan `node-exporter` **DOWN** dengan galat `lookup node-exporter ... no such host`, dan halaman Alerts menampilkan `TargetDown` **FIRING**. Setelah pemulihan seluruh rule kembali **INACTIVE**.

Perubahan status: *inactive → pending* (begitu `up == 0` terdeteksi) → *firing* (setelah kondisi bertahan lebih dari 1 menit) → *inactive* (setelah `up` kembali 1).

### Pertanyaan lanjutan

Pengujian hanya membuktikan evaluasi rule di Prometheus. Yang belum terbukti:

1. **Pengiriman notifikasi**: stack tidak memiliki Alertmanager, sehingga routing, receiver, dan pesan ke kanal (email/chat) tidak diuji.
2. Notifikasi *resolved*, grouping, inhibition, dan silence.
3. Perilaku saat target berkedip (*flapping*) di sekitar batas `for`.
4. Kondisi saat Prometheus sendiri mati (perlu pemantauan dari luar, misalnya *dead man's switch*).

## Screenshot (Bukti)

![Status pending lalu firing setelah node-exporter dihentikan](images/nomor-17a.png)

![Pemulihan node-exporter dan alert hilang](images/nomor-17b.png)

![Halaman Alerts: TargetDown FIRING](images/web-prometheus-alerts-targetdown.png)

![Halaman Targets: node-exporter DOWN](images/web-prometheus-targets-down.png)

![Halaman Alerts setelah pemulihan](images/web-prometheus-alerts.png)
