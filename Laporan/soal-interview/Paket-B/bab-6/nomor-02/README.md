# Nomor 2 — Verifikasi Record dan JSONB

## Pertanyaan

**Demonstrasi:** Jalankan query distribusi per tag dari `queries/analysis.sql` dan `SELECT pg_typeof(data), count(*) FROM logs.fluentbit GROUP BY pg_typeof(data);`. Jelaskan di mana `container_name`, `source`, dan isi log aplikasi disimpan.

**Pertanyaan lanjutan:** Bagaimana membuat `severity` bisa di-query sebagai field tersendiri?

## Jawaban

### Demonstrasi

Distribusi per tag (bagian 2 `analysis.sql`): `generator-auth-1` 240, `generator-api-1` 200, `generator-worker-1` 200. Kelebihan 40 baris pada `auth` berasal dari dua run generator canary sebelumnya (masing-masing 20 baris, skenario Nomor 8).

Tipe kolom: `pg_typeof(data) = jsonb` untuk seluruh 640 baris. Kunci objek `data`: `container_id`, `container_name`, `date`, `log`, `source`.

| Informasi | Lokasi | Contoh |
|---|---|---|
| `container_name` | `data->>'container_name'` (metadata Docker driver) | `/ghazi-logging-generator-worker-1` |
| `source` | `data->>'source'` (metadata Docker driver) | `stdout` |
| Isi log aplikasi | `data->>'log'`, berupa **string** JSON yang belum dipecah | `{"service":"worker","severity":"ERROR","event":"retry_test","attempt":20}` |

### Pertanyaan lanjutan

Cara yang diuji adalah **view** yang mengurai `data->>'log'` menjadi JSONB:

```sql
CREATE OR REPLACE VIEW logs.app_events AS
SELECT time, tag,
       CASE WHEN left(ltrim(data->>'log'),1)='{' AND (data->>'log') IS JSON OBJECT
            THEN (data->>'log')::jsonb END AS event
FROM logs.fluentbit;
```

Hasil `event->>'severity'` per tag (30 menit terakhir): api **WARN 20**, auth **INFO 20**, worker **ERROR 20**. Syarat `IS JSON OBJECT` mencegah satu baris non-JSON menggagalkan seluruh kueri.

Alternatif lain: kolom *generated* atau indeks ekspresi pada `(data->>'log')::jsonb->>'severity'`, atau filter `parser` JSON di Fluent Bit agar field `severity` sudah terpisah sebelum disimpan.

## Screenshot (Bukti)

![Distribusi per tag, tipe jsonb, dan kunci data](images/nomor-02a.png)

![Contoh record dan view severity](images/nomor-02b.png)
