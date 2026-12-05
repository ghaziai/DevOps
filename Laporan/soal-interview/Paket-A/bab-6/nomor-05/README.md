# Nomor 5 — Buffering saat Backend Mati

## Pertanyaan

**Demonstrasi:** Jalankan `./scripts/test-buffering.sh` dan tunjukkan `docker compose logs --tail 200 fluent-bit` saat PostgreSQL berhenti. Jelaskan apa yang Anda lihat dan buffer mana yang bekerja.

**Pertanyaan lanjutan:** Mengapa kriteria PASS pengujian ini bukan "tidak ada pesan galat"?

## Jawaban

### Demonstrasi

| Tahap | Bukti |
|---|---|
| PostgreSQL dihentikan | `Container ghazi-logging-postgres-db-1 Stopped` |
| Log Fluent Bit | `[error] [output:pgsql:pgsql.0] server closed the connection unexpectedly` dan `[ warn] [engine] failed to flush chunk '1-1796747756...flb', retry in 7 seconds` |
| Metrik saat gangguan | `retries` naik dari 4 menjadi 6, `retried_records` 6, `dropped` 0 |
| Volume buffer `flb-storage` | 8 KB |
| Hasil skrip | Jumlah awal **760**, `[PASS] Jumlah sesudah pemulihan: 820`, kenaikan **60** |

Buffer yang bekerja:

1. **Buffer filesystem Fluent Bit** (`storage.type filesystem`, `storage.path /var/log/flb-storage`, volume `flb-storage`, batas `storage.total_limit_size 256M`). Chunk yang gagal dikirim ditahan lalu dikirim ulang.
2. **Buffer logging driver Docker** (`fluentd-async: "true"`), terbatas di memori daemon.

Temuan: `test-buffering.sh` menjalankan `docker compose up -d` untuk generator. Karena rantai `depends_on` (generator → fluent-bit → postgres-db), perintah tersebut ikut menyalakan kembali `postgres-db` (`Container ghazi-logging-postgres-db-1 Starting`). Akibatnya backend hanya mati beberapa detik. Retry tetap terbukti, tetapi durasi gangguan tidak sampai 25 detik seperti tertulis di skrip.

### Pertanyaan lanjutan

Pesan galat justru **diharapkan** muncul karena menjadi bukti bahwa backend benar-benar gagal dan retry berjalan. Kriteria yang sahih:

1. Kegagalan output terlihat (`failed to flush chunk`, `retries` naik).
2. Collector tetap hidup.
3. Jumlah record **bertambah** setelah pemulihan (+60) dengan `dropped_records = 0`.

Pengujian ini tidak menjamin *exactly-once*: retry dapat menggandakan record, dan buffer yang penuh dapat membuang data.

## Screenshot (Bukti)

![Uji buffering, log retry Fluent Bit, metrik, dan hasil PASS](images/nomor-05.png)
