# Nomor 12 — Validasi Rule Sebelum Dijalankan

## Pertanyaan

**Demonstrasi:** Jalankan `promtool check config` dan `promtool test rules` dengan perintah `docker compose run ... --entrypoint /bin/promtool` dari cheatsheet. Jelaskan apa yang dibuktikan dan tidak dibuktikan oleh masing-masing.

**Pertanyaan lanjutan:** Ubah `eval_time` pada `rules.test.yml` menjadi `1m`. Apakah test masih lulus, dan mengapa?

## Jawaban

### Demonstrasi

| Perintah | Hasil |
|---|---|
| `promtool check config /etc/prometheus/prometheus.yml` | `SUCCESS: 2 rule files found`; `recording-rules.yml` 5 rules; `alert-rules.yml` 5 rules |
| `promtool test rules /etc/prometheus/tests/rules.test.yml` | `SUCCESS` |

| | Dibuktikan | Tidak dibuktikan |
|---|---|---|
| `check config` | Sintaks YAML konfigurasi dan berkas rule valid, PromQL dapat di-parse, berkas rule ditemukan | Target dapat dijangkau, nama metrik benar-benar ada, rule memberi hasil yang diharapkan |
| `test rules` | Logika alert pada deret sintetis: `TargetDown` firing pada waktu yang diuji dengan label dan anotasi yang tepat | Perilaku dengan data nyata, pengiriman notifikasi, dan routing Alertmanager |

### Pertanyaan lanjutan

**Tidak lulus.** Uji pada salinan sementara (berkas asli tidak diubah) menghasilkan `FAILED: alertname: TargetDown, time: 1m, exp: [...], got: []`.

Penyebab: deret uji `up` bernilai `'1 0 0 0'` dengan `interval: 1m`, sehingga `up` baru menjadi 0 pada menit ke-1. Rule memiliki `for: 1m`, jadi pada 1m alert baru berstatus *pending*. Status *firing* baru tercapai pada 2m, sesuai `eval_time` asli. `promtool test rules` hanya membandingkan alert yang firing.

## Screenshot (Bukti)

![promtool check config dan test rules](images/nomor-12a.png)

![Uji eval_time 1m gagal (got: [])](images/nomor-12b.png)
