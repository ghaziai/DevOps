# Nomor 9 — Kebijakan Retensi

## Pertanyaan

**Demonstrasi:** Tunjukkan query `DELETE` yang dikomentari di `analysis.sql`, lalu rancang kebijakan retensi tujuh hari.

**Pertanyaan lanjutan:** Kolom `time` bertipe `TIMESTAMP WITHOUT TIME ZONE`. Apa risikonya untuk retensi dan korelasi waktu?

## Jawaban

### Demonstrasi

`analysis.sql` baris 48–50:

```sql
-- Contoh retensi; tinjau dahulu sebelum menghapus data.
-- DELETE FROM logs.fluentbit
-- WHERE time < CURRENT_TIMESTAMP - INTERVAL '7 days';
```

Perintah dikomentari agar log tidak terhapus tanpa peninjauan. Pratinjau dengan `count(*)`:

| Kolom | Nilai |
|---|---|
| kandidat_hapus | **520** baris |
| terlama | 2026-11-17 08:51:28 |
| terbaru (kandidat) | 2026-11-24 12:18:51 |
| tz_server | UTC |

Kandidat tidak dihapus karena merupakan bukti percobaan.

Rancangan retensi tujuh hari:

```sql
-- dijalankan terjadwal harian, berulang sampai 0 baris terhapus
DELETE FROM logs.fluentbit WHERE ctid IN (
  SELECT ctid FROM logs.fluentbit
  WHERE time < (now() AT TIME ZONE 'UTC') - INTERVAL '7 days'
  LIMIT 5000);
```

1. Pratinjau jumlah kandidat dan ekspor bukti yang perlu disimpan (Nomor 10) sebelum penghapusan.
2. Hapus per batch 5.000 baris agar tidak mengunci tabel lama.
3. Jalankan harian di luar jam sibuk dengan akun khusus retensi (bukan akun ingest), lalu `VACUUM`.
4. Untuk volume besar, partisi tabel per hari sehingga retensi cukup `DROP PARTITION`.

### Pertanyaan lanjutan

Tipe kolom terbukti `timestamp without time zone`. Nilai disimpan tanpa informasi zona; di lab ini isinya UTC (baris terbaru 16:30:23, jam host 16:31:27 UTC atau 23:31:27 WIB).

Risiko:

- `CURRENT_TIMESTAMP`/`now()` bertipe *with time zone* dan bergantung pada zona sesi. Jika zona server atau sesi bukan UTC, batas retensi bergeser sebesar selisih zona (misalnya 7 jam untuk WIB), sehingga data terhapus terlalu banyak atau terlalu sedikit.
- Korelasi dengan sistem lain (Prometheus, log aplikasi yang memakai UTC) salah jika pembaca menganggap nilainya waktu lokal.

Perbaikan: bandingkan dengan `now() AT TIME ZONE 'UTC'` atau ubah kolom menjadi `timestamptz`.

## Screenshot (Bukti)

![DELETE terkomentar, pratinjau kandidat, tipe kolom, dan jam host](images/nomor-09.png)
