# Nomor 7 — Rekonsiliasi Kelengkapan Event

## Pertanyaan

**Demonstrasi:** Hitung event per service yang tersimpan di PostgreSQL. Setiap generator menghasilkan 20 baris per run. Bandingkan dengan jumlah yang dihasilkan dan yang diterima Fluent Bit, lalu jelaskan setiap selisih.

**Pertanyaan lanjutan:** Bagaimana mendeteksi dan mencegah record ganda?

## Jawaban

### Demonstrasi

| Tahap | Dihasilkan | Fluent Bit input | Fluent Bit output pgsql | api | auth | worker |
|---|---|---|---|---|---|---|
| Sebelum run | — | 60 | 60 | 180 | 220 | 180 |
| Sesudah run | 3 × 20 = **60** | 120 | 120 | 200 | 240 | 200 |
| **Selisih** | 60 | **+60** | **+60** | **+20** | **+20** | **+20** |

Pada jendela satu menit terakhir, setiap tag memiliki 20 baris dengan 20 nilai urutan unik (`sequence`, `duration_ms`, `attempt`). Kelompok baris identik = **0**.

Tidak ada selisih: 60 dihasilkan, 60 diterima, 60 diproses output, dan 60 tersimpan, sehingga tidak ada kehilangan maupun duplikasi pada run ini. Total per tag yang tidak sama (auth lebih 40) berasal dari run canary sebelumnya, karena tabel menyimpan seluruh riwayat run; rekonsiliasi dilakukan dengan selisih sebelum dan sesudah.

### Pertanyaan lanjutan

**Deteksi**: cari kombinasi yang seharusnya unik.

```sql
SELECT count(*) FROM (
  SELECT 1 FROM logs.fluentbit GROUP BY tag, time, data HAVING count(*) > 1) x;
```

Alternatif yang lebih tepat: kelompokkan berdasarkan ID event di dalam `data->>'log'` (misalnya `sequence` per tag atau `request_id` + event).

**Pencegahan**: pengiriman Fluent Bit bersifat *at-least-once*, dan plugin `pgsql` tidak melakukan deduplikasi. Sisipkan ID event unik di sumber, lalu terapkan *unique index* pada tabel staging dengan `INSERT ... ON CONFLICT DO NOTHING`, atau deduplikasi saat kueri.

## Screenshot (Bukti)

![Metrik dan jumlah per tag sebelum run](images/nomor-07a.png)

![Metrik, jumlah per tag, nilai unik, dan pemeriksaan duplikat sesudah run](images/nomor-07b.png)
