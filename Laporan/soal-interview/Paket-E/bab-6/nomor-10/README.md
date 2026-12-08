# Nomor 10 — Ekspor Log sebagai Evidence

## Pertanyaan

**Demonstrasi:** Ekspor log satu rentang waktu ke file dengan `\copy (SELECT ...) TO ...`, lalu buat checksumnya dengan `sha256sum`. Jelaskan informasi apa yang harus menyertai ekspor itu.

**Pertanyaan lanjutan:** Kapan PostgreSQL tidak lagi cocok sebagai backend log utama?

## Jawaban

### Demonstrasi

| Langkah | Hasil |
|---|---|
| `\copy (SELECT time, tag, data->>'log' ... WHERE time >= now() UTC - 2 jam ORDER BY time) TO '/tmp/log-export-20261208.csv' WITH CSV HEADER` | `COPY 120` |
| `docker compose cp postgres-db:/tmp/... reports/log-export-20261208.csv` | Berkas tersalin ke host |
| `sha256sum` | `915c13d01e0238a77a92c2ef18395b5411f7483549503eb921ae44fc0aba6da3` |
| `wc -l` | 121 baris (120 data + header) |
| `sha256sum -c` | `reports/log-export-20261208.csv: OK` |

`\copy` berjalan di sisi klien `psql` di dalam container, sehingga berkas disalin ke host dengan `docker compose cp`. Berkas ekspor sebelumnya (`log-export.csv`) tetap disimpan.

Informasi yang menyertai ekspor (`reports/log-export-20261208.meta.txt`):

- pengekspor dan host: `ghazi@pens-devsecops`;
- waktu ekspor UTC: `2026-12-08T16:31:33Z`;
- sumber: project `ghazi-logging`, database, tabel `logs.fluentbit`;
- rentang waktu dan zonanya: 2 jam terakhir, kolom `time` dalam UTC;
- filter dan teks kueri;
- jumlah baris data: 120;
- SHA-256 berkas;
- versi perangkat lunak: PostgreSQL 16.15.

### Pertanyaan lanjutan

PostgreSQL tidak lagi cocok bila:

- volume dan laju tulis sangat besar (ratusan GB per hari), sehingga tabel membengkak dan `VACUUM` serta indeks GIN menjadi mahal;
- dibutuhkan pencarian teks bebas yang cepat atas log tidak terstruktur;
- retensi panjang harus berbiaya rendah (penyimpanan objek, kompresi kolumnar);
- perlu skala horizontal atau banyak tenant.

Alternatifnya Loki, Elasticsearch/OpenSearch, atau ClickHouse. Untuk skala lab, PostgreSQL memadai karena mendukung SQL, JSONB, dan kontrol hak akses yang jelas.

## Screenshot (Bukti)

![Ekspor \copy, salin ke host, dan checksum](images/nomor-10a.png)

![Metadata ekspor dan isi folder reports](images/nomor-10b.png)
