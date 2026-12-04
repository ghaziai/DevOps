# Nomor 22 — Tahap B: Failure Injection Mode `timeout`

## Pertanyaan

**Demonstrasi:** Aktifkan mode `timeout` dan kirim pendaftaran baru. Tanpa membuka kode aplikasi, temukan service pertama yang menghasilkan `WARN` atau `ERROR`, rekonstruksi urutan `verification_started`, `verification_retry`, dan `dependency_timeout`, lalu buktikan dampaknya pada status transaksi.

**Pertanyaan lanjutan:** Mengapa status container `Up` tidak membuktikan fungsi bisnis sehat?

## Jawaban

### Demonstrasi

- Mode insiden: `[PASS] Mode insiden: timeout`
- `request_id`: `REQ-ea4783ccc8ff43ab931cf400e05c1dda`
- Service pertama yang menghasilkan WARN: **verification-worker**, event `verification_retry`, 15:18:55.230 UTC.

| waktu_event | service | severity | event | attempt | error |
|---|---|---|---|---|---|
| 15:18:54.396 | registration-api | INFO | registration_submitted | | |
| 15:18:55.214 | verification-worker | INFO | verification_started | | |
| 15:18:55.230 | verification-worker | WARN | verification_retry | 1 | |
| 15:18:56.247 | verification-worker | WARN | verification_retry | 2 | |
| 15:18:57.264 | verification-worker | WARN | verification_retry | 3 | |
| 15:18:58.279 | verification-worker | ERROR | dependency_timeout | 3 | VERIFY-TIMEOUT |

Dampak di database transaksi: `public_id 750505d5`, status **FAILED**, attempt 3, `failure_code VERIFY-TIMEOUT`.

### Pertanyaan lanjutan

Pada saat yang sama keenam container tetap `Up`, lima di antaranya `healthy`. Status `Up` dan healthcheck hanya memeriksa proses hidup dan endpoint dasar merespons, bukan keberhasilan alur bisnis yang bergantung pada dependensi eksternal. Kesehatan fungsi bisnis dibuktikan dari event log (`dependency_timeout`) dan status transaksi (`FAILED`).

## Screenshot (Bukti)

![Service pertama WARN, kronologi, status FAILED, dan container Up](images/nomor-22.png)
