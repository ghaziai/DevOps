# Nomor 20 — Integrasi Log Bab 6 ke Grafana

## Pertanyaan

**Demonstrasi:** Jalankan `./scripts/connect-bab6.sh`, lalu di Grafana Explore query `logs.fluentbit` dengan `$__timeFilter(time)` pada rentang yang sama dengan kenaikan CPU container. Jelaskan apa yang dilakukan script dan apa yang bisa Anda simpulkan.

**Pertanyaan lanjutan:** Script gagal dengan pesan "Network Bab 7 belum tersedia". Apa artinya, dan bagaimana memperbaikinya?

## Jawaban

### Demonstrasi

Prasyarat terpenuhi: container `pmb-lab-log-db-1` berjalan dan network `bab7-monitoring-net` tersedia. Script menghasilkan `[PASS] PostgreSQL Bab 6 terhubung dengan role read-only.`

Langkah script:

1. Memuat `.env` Bab 7 dan Bab 6.
2. Mencari container `log-db` Portal PMB.
3. Memastikan network `bab7-monitoring-net` ada.
4. Menyambungkan `log-db` ke network tersebut dengan alias `postgres-db`, sehingga Grafana menjangkaunya tanpa mempublikasikan port PostgreSQL. Hasil: `bab7-monitoring-net alias=[postgres-db]`.
5. Membuat role pembaca Grafana dengan hak `CONNECT`, `USAGE` pada schema `logs`, dan `SELECT` saja.
6. Me-restart Grafana (`Up 41 seconds`, health `database: ok`).

Kueri melalui datasource `PostgreSQL Logs Bab 6` dengan `$__timeFilter(time)` untuk 30 menit terakhir (mencakup load test Nomor 16, 15:53–15:57 UTC): `pmb-lab-registration-api-1` **668** baris dan `pmb-lab-auth-service-1` **334** baris. Explore menampilkan kolom `time`, `tag`, `container_name`, dan `log_message`.

Role baca-saja terbukti: `SELECT count(*)` berhasil (18.746 baris), sedangkan `DELETE` ditolak `permission denied for table fluentbit` (dibungkus `BEGIN ... ROLLBACK`).

Kesimpulan: jalur data log ke Grafana berfungsi dan aman (baca-saja, tanpa port terbuka). Pada rentang load test, log hanya berisi lalu lintas latar layanan PMB; `load-generator` tidak menulis log ke database ini. Karena itu **tidak ada bukti sebab-akibat** antara kenaikan CPU dan event aplikasi; yang terbukti hanya metrik dan log dapat dikorelasikan pada rentang waktu yang sama.

### Pertanyaan lanjutan

Script memeriksa `docker network inspect bab7-monitoring-net`. Pesan tersebut berarti network belum ada, yaitu stack Bab 7 belum pernah dibuat atau sudah dihapus dengan `docker compose down` (`stop` tidak menghapus network).

Perbaikan: jalankan stack Bab 7 (`cd monitoring-lab && docker compose up -d`), pastikan `docker network ls | grep bab7-monitoring-net` menampilkan network, lalu jalankan ulang `./scripts/connect-bab6.sh`. Pesan ini tidak dipicu dengan sengaja agar network yang sedang dipakai tidak dihapus.

## Screenshot (Bukti)

![Eksekusi connect-bab6.sh dan alias jaringan log-db](images/nomor-20a.png)

![Kueri $__timeFilter melalui Grafana dan uji role baca-saja](images/nomor-20b.png)

![Grafana Explore: logs.fluentbit dengan $__timeFilter](images/web-grafana-explore-postgres.png)
