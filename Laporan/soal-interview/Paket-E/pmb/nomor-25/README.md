# Nomor 25 — Privasi, Kepercayaan, dan Kesiapan Produksi

## Pertanyaan

**Demonstrasi:** Tunjukkan hasil pemeriksaan secret dan data pribadi pada log yang tersimpan, serta checksum konfigurasi yang dipakai saat pengujian. Jelaskan mengapa nama dan email tidak dimasukkan ke structured log, dan bagaimana Anda memperlakukan `request_id` dari client.

**Pertanyaan lanjutan:** Kontrol apa yang harus ditambahkan sebelum arsitektur serupa dipakai di produksi?

## Jawaban

### Demonstrasi

| Pemeriksaan | Hasil |
|---|---|
| Baris log berisi pola secret (`password`, `authorization`, `bearer`, `cookie`, `session_secret`, `api_key`) | **0** |
| Baris log berisi email `@example.test` atau nama `Mahasiswa` | **0** |
| Database transaksi | Nama `Mahasiswa ...`, domain email `example.test` |
| Contoh structured log | `{"timestamp":...,"service":"registration-api","severity":"INFO","event":"registration_submitted","request_id":"REQ-5e4a5fc7..."}` |
| Checksum konfigurasi | `sha256sum --quiet -c reports/config-sha256.txt` → OK (berkas `compose.yaml`, `app/*.py`, dan lainnya tidak berubah sejak pengujian) |

**Nama dan email tidak masuk structured log** karena merupakan data pribadi. Log direplikasi ke banyak tempat (buffer, database log, backup, dashboard) dengan retensi dan hak baca yang lebih longgar daripada database transaksi. Log cukup memuat pengenal teknis (`request_id`, `user_ref`) yang dapat dihubungkan ke data pribadi hanya melalui database transaksi yang aksesnya terbatas.

**Perlakuan `request_id` dari client** (`app/common.py`): header `X-Request-ID` hanya diterima bila cocok dengan `^[A-Za-z0-9][A-Za-z0-9._:-]{7,127}$`; jika tidak cocok, server membuat ID baru.

| Header dikirim | Balasan |
|---|---|
| `REQ-klien-12345678` | `REQ-klien-12345678` (dipertahankan) |
| `x` | `REQ-e453dd0f...` (diganti) |
| `<script>alert(1)</script>` | `REQ-678fd382...` (diganti) |

Validasi ini mencegah injeksi log, karakter berbahaya, dan nilai yang terlalu panjang masuk ke sistem log.

### Pertanyaan lanjutan

| Area | Kontrol |
|---|---|
| Transportasi | TLS pada Docker driver → Fluent Bit dan Fluent Bit → PostgreSQL |
| Rahasia | Secret manager dan rotasi berkala, bukan `.env` atau variabel lingkungan yang terbaca lewat `docker inspect` |
| Akses | Role per peran, akun ingest tanpa `CREATE`, akses baca log dibatasi dan diaudit, autentikasi pengguna nyata |
| Integritas log | Penyimpanan *append-only* atau WORM, checksum atau tanda tangan ekspor, pemisahan admin log dan admin aplikasi |
| Ketersediaan | Pemantauan buffer dan `retries` dengan alert sebelum batas 256 MB, replikasi dan backup database log |
| Privasi | Redaction di sumber dan di collector, kebijakan retensi tertulis, klasifikasi data |
| Operasional | Alertmanager dengan routing notifikasi, runbook insiden, uji pemulihan berkala |

## Screenshot (Bukti)

![Pemeriksaan secret dan data pribadi, request_id, dan checksum konfigurasi](images/nomor-25.png)
