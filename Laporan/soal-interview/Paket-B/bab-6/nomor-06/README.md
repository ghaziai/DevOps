# Nomor 6 — Monitoring Collector

## Pertanyaan

**Demonstrasi:** Jalankan `curl -fsS http://127.0.0.1:2020/api/v1/health` dan `curl -fsS http://127.0.0.1:2020/api/v1/metrics`. Jelaskan arti angka-angka pada metrics.

**Pertanyaan lanjutan:** Health OK tetapi tabel tidak bertambah. Metric mana yang Anda lihat pertama kali?

## Jawaban

### Demonstrasi

Endpoint health menjawab **HTTP 200**. Konfigurasi hanya mengaktifkan `HTTP_Server On` dan `HTTP_Port 2020`, tanpa `Health_Check`, sehingga respons ini hanya menandakan proses Fluent Bit hidup.

| Metrik | Nilai | Arti |
|---|---|---|
| `input.forward.0.records` | 120 | Record yang diterima dari Docker driver |
| `input.forward.0.bytes` | 29.466 | Volume data masuk |
| `input.storage_backlog.1.records` | 0 | Tidak ada backlog chunk dari buffer filesystem |
| `output.pgsql.0.proc_records` | 120 | Record yang berhasil ditulis ke PostgreSQL |
| `output.pgsql.0.errors / retries / dropped_records` | 0 / 0 / 0 | Tidak ada kegagalan, retry, atau data dibuang |
| `output.stdout.1.proc_records` | 120 | Salinan ke stdout, sama dengan output utama |
| `storage_layer.chunks` | total 0 | Tidak ada chunk tertahan |

Input 120 sama dengan output 120 (dua run generator × 60 baris), sehingga seluruh record terkirim.

### Pertanyaan lanjutan

Pertama melihat **`input.forward.0.records`**:

1. Jika **tidak naik**, masalah ada di hulu: generator tidak berjalan, `fluentd-address` salah, atau port 24224 tidak terjangkau.
2. Jika **naik** tetapi `output.pgsql.0.proc_records` tidak mengikuti, periksa `retries`, `errors`, `dropped_records`, backlog `storage_backlog`, lalu log Fluent Bit (PostgreSQL mati, kredensial atau hak akses salah, tabel tidak ada).

## Screenshot (Bukti)

![Health, metrics, dan storage Fluent Bit](images/nomor-06.png)
