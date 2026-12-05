# Nomor 21 — Tahap A: Baseline Transaksi Normal

## Pertanyaan

**Demonstrasi:** Dalam mode `none`, kirim satu pendaftaran. Catat `request_id` dan rentang waktunya, tampilkan kronologi event untuk `request_id` tersebut dari centralized log, lalu buktikan status akhirnya `VERIFIED` di database transaksi.

**Pertanyaan lanjutan:** Apa beda event time, waktu penerimaan collector, dan waktu penyimpanan database? Mana yang Anda pakai untuk kronologi?

## Jawaban

### Demonstrasi

- Mode insiden: `[PASS] Mode insiden: none`
- `request_id`: `REQ-45194f052fc34ba9bbfe0c94cc76ecad`
- Rentang waktu: 15:18:11–15:18:18 UTC

| waktu_collector | waktu_event | service | severity | event | attempt |
|---|---|---|---|---|---|
| 15:18:11.000 | 15:18:11.665 | registration-api | INFO | registration_submitted | |
| 15:18:11.000 | 15:18:11.824 | verification-worker | INFO | verification_started | |
| 15:18:12.000 | 15:18:12.841 | verification-worker | INFO | verification_completed | 1 |

Database transaksi: `public_id 4c2b4c4a`, status **VERIFIED**, attempt 1, submitted 15:18:11, updated 15:18:12.

### Pertanyaan lanjutan

| Waktu | Sumber | Sifat |
|---|---|---|
| Event time | Field `timestamp` di JSON log, ditulis aplikasi saat kejadian | Presisi milidetik, mencerminkan urutan di sumber |
| Waktu collector | Kolom `time` di `logs.fluentbit`, timestamp record saat diterima Docker driver/Fluent Bit | Resolusi detik (`.000`), dapat tertunda oleh buffer |
| Waktu penyimpanan | Saat baris berhasil di-INSERT ke PostgreSQL | Dapat jauh setelah kejadian bila backend mati (Nomor 24) |

Kronologi disusun dengan **event time** karena berasal dari sumber kejadian dan berpresisi milidetik. Waktu collector hanya dipakai untuk memeriksa keterlambatan pipeline.

## Screenshot (Bukti)

![Kronologi request_id dan status VERIFIED](images/nomor-21.png)
