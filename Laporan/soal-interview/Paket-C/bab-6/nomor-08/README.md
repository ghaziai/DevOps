# Nomor 8 — Redaction dengan Nilai Canary

## Pertanyaan

**Demonstrasi:** Tambahkan token sintetis (canary) ke salah satu generator, pasang filter redaction, lalu buktikan dengan query `ILIKE` bahwa nilai itu tidak sampai ke PostgreSQL.

**Pertanyaan lanjutan:** Selain PostgreSQL, ke mana lagi canary itu bisa bocor?

## Jawaban

### Demonstrasi

Perubahan dipasang lewat berkas override (`compose.canary.yaml`, `compose.redact.yaml`); `compose.yaml` dan `fluent-bit.conf` asli tidak diubah.

| Tahap | Perintah inti | Hasil |
|---|---|---|
| 1. Canary tanpa filter (T1 = 16:36:37 UTC) | `up -d --force-recreate generator-auth` dengan `compose.canary.yaml` | **20** baris berisi `CANARY-GHAZI-8841` tersimpan |
| 2. Validasi konfigurasi | `fluent-bit --dry-run` dengan `compose.redact.yaml` | `configuration test is successful` |
| 3. Filter aktif (T0 = 16:37:13 UTC) | Fluent Bit dan generator dibuat ulang dengan override redact | canary baru = **0**, `[REDACTED]` baru = **20** |

Filter `lua` (`script /fluent-bit/etc/redact.lua`, `call redact`) mengganti pola `CANARY%-[%w%-]+` menjadi `[REDACTED]` sebelum record sampai ke output. Contoh baris tersimpan: `{"service":"auth",...,"sequence":20,"token":"[REDACTED]"}`.

Setelah pengujian, konfigurasi dasar dipulihkan dengan `docker compose up -d --force-recreate fluent-bit` (jumlah kata `lua` di konfigurasi aktif = 0). Baris canary tahap 1 tidak dihapus sebagai bukti.

### Pertanyaan lanjutan

- **Log lokal Docker** (terbukti): `docker compose logs generator-auth` masih memuat **20** baris berisi canary, karena Docker menyimpan salinan log (dual logging) sebelum dikirim ke Fluent Bit.
- Buffer filesystem Fluent Bit: chunk disimpan sebelum filter dijalankan.
- Output lain, misalnya `stdout` Fluent Bit.
- Backup database, berkas ekspor (Nomor 10), riwayat shell, variabel lingkungan container, dan sistem observabilitas lain.

Redaction paling efektif dilakukan di sumber: aplikasi tidak mencetak nilai rahasia.

## Screenshot (Bukti)

![Tahap 1: canary tersimpan tanpa filter](images/nomor-08a.png)

![Tahap 2: filter aktif, canary 0, REDACTED 20](images/nomor-08b.png)

![Kebocoran di log lokal Docker dan pemulihan konfigurasi](images/nomor-08c.png)
