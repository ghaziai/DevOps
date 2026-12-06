# Nomor 24 — Tahap D: Resilience Logging saat `log-db` Mati

## Pertanyaan

**Demonstrasi:** Hentikan `log-db`, hasilkan transaksi baru, amati retry dan penggunaan buffer Fluent Bit, jalankan kembali `log-db`, lalu buktikan backlog terkirim. Tunjukkan juga cara Anda mendeteksi record ganda.

**Pertanyaan lanjutan:** Apa yang terjadi bila buffer Fluent Bit mencapai batas 256 MB?

## Jawaban

### Demonstrasi

| Tahap | Bukti |
|---|---|
| Sebelum | 18.933 baris log; `pgsql.0 proc=1592 retries=0 dropped=0` |
| `log-db` dihentikan | 16:22:37 UTC |
| Transaksi baru | `REQ-773d5d566e034f37a12f2561dfc39824` → **VERIFIED**, attempt 1 (fungsi bisnis tidak bergantung pada log-db) |
| Log Fluent Bit | `could not translate host name "log-db"`, `connection not open`, `failed to flush chunk '1-1796746968...flb'` |
| Metrik saat mati | `retries=25`, `retried_records=53`, `errors=0`, `dropped=0` |
| Buffer `pmb-lab_fluent-bit-buffer` | 60 KB |
| `log-db` dijalankan kembali | healthy 16:23:15 UTC |
| Sesudah | 18.979 baris (+46); `proc=1639 retries=38 retried_records=79 dropped=0` |
| Kronologi request tadi | Lengkap 3 event: `registration_submitted`, `verification_started`, `verification_completed` |

Waktu collector (16:22:37–16:22:38) tercatat saat `log-db` mati, membuktikan record ditahan di buffer lalu dikirim setelah pemulihan. Konfigurasi output: `Retry_Limit no_limits`, `storage.total_limit_size 256M`.

Deteksi record ganda:

- Baris identik (`tag`, `time`, `data`): **3 kelompok**. Ini kandidat duplikat dari retry (*at-least-once*), atau baris sah yang identik karena kolom `time` beresolusi detik.
- Event bisnis ganda (`registration_submitted` per `request_id`): **0**.

Deduplikasi yang andal memakai ID bisnis (`request_id` + event), bukan isi baris.

### Pertanyaan lanjutan

`storage.total_limit_size 256M` membatasi total chunk yang tertahan untuk output `pgsql`. Berdasarkan dokumentasi Fluent Bit (tidak diuji sampai penuh), saat batas tercapai **chunk tertua dibuang** untuk memberi ruang data baru, sehingga log lama hilang permanen dan `dropped_records` naik. Tekanan juga merambat ke hulu: buffer driver Docker yang asinkron ikut penuh dan dapat membuang log. Pemantauan ukuran buffer dan `retries` harus memberi peringatan sebelum batas tercapai.

## Screenshot (Bukti)

![log-db mati: transaksi VERIFIED, retry, metrik, dan buffer](images/nomor-24a.png)

![log-db pulih: backlog terkirim dan deteksi duplikat](images/nomor-24b.png)
