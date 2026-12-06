# Nomor 23 — Tahap C: Recovery dan Transaksi yang Gagal

## Pertanyaan

**Demonstrasi:** Kembalikan mode ke `none` dan kirim transaksi baru. Tunjukkan bahwa transaksi baru menjadi `VERIFIED`, sementara transaksi insiden tetap `FAILED`. Jelaskan mengapa, lalu usulkan strategi retry terkontrol atau dead-letter queue.

**Pertanyaan lanjutan:** Apa risikonya jika transaksi `FAILED` diproses ulang otomatis tanpa idempotensi?

## Jawaban

### Demonstrasi

| Transaksi | request_id | Status | Attempt | failure_code |
|---|---|---|---|---|
| Baru (mode `none`) | `REQ-5e4a5fc7...` (`a7961fde`) | **VERIFIED** | 1 | — |
| Insiden (Nomor 22) | `REQ-ea4783cc...` (`750505d5`) | **FAILED** | 3 | VERIFY-TIMEOUT |

Penyebab: worker hanya mengambil transaksi `WHERE status = 'SUBMITTED'` (`app/worker.py` baris 31). Transaksi yang sudah `FAILED` tidak pernah diambil lagi, sehingga pemulihan dependensi tidak memulihkan transaksi lama.

Usulan strategi:

1. **Dead-letter queue**: transaksi `FAILED` dicatat di tabel terpisah beserta `failure_code`, jumlah attempt, dan waktu.
2. **Requeue terkontrol**: operator mengembalikan transaksi ke `SUBMITTED` secara eksplisit setelah dependensi pulih, dengan jejak audit.
3. **Retry otomatis terbatas**: backoff eksponensial dengan batas attempt dan hanya untuk galat sementara (`VERIFY-TIMEOUT`), bukan galat validasi.
4. **Idempotency key** per transaksi (`public_id`) agar pemrosesan ulang tidak menggandakan efek.

### Pertanyaan lanjutan

- Verifikasi atau efek samping ganda (notifikasi, pembayaran, perubahan status) untuk transaksi yang sama.
- *Race condition* bila dua worker memproses transaksi yang sama.
- *Retry storm* yang membebani dependensi yang sedang gagal.
- Jejak audit menjadi tidak konsisten dan sulit direkonsiliasi.

## Screenshot (Bukti)

![Transaksi baru VERIFIED, transaksi insiden FAILED, dan kondisi worker](images/nomor-23.png)
