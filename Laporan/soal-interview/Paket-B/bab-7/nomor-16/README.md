# Nomor 16 — Load Test dan Denominator CPU

## Pertanyaan

**Demonstrasi:** Jalankan `docker compose --profile load up -d load-generator`, amati CPU container dan CPU host selama 2 menit, lalu hentikan generator. Jelaskan angka yang Anda lihat.

**Pertanyaan lanjutan:** Bagaimana Anda membuktikan kenaikan CPU host berasal dari load generator, bukan proses lain?

## Jawaban

### Demonstrasi

| Pengukuran | Nilai |
|---|---|
| CPU host sebelum beban | 4,911% |
| Batas `load-generator` di `compose.yaml` | `cpus: 0.50`, profil `load` |
| Mulai beban | 15:53:44 UTC; diukur 15:55:44 UTC (120 detik) |
| CPU `load-generator` (`container:cpu_usage_cores:rate1m`) | **0,5 core** |
| CPU host saat beban | **13,044%** |
| Jumlah vCPU host | 6 |
| `docker stats` load-generator | 48,01% (persen dari satu core) |
| Alert `ContainerHighCPU` (`> 0.30`, `for: 1m`) | **firing** |
| Setelah stop (+75 s) | series load-generator = 0; CPU host 4,737% |

Denominator CPU host adalah seluruh 6 vCPU. Beban 0,5 core setara 0,5 / 6 = **8,3 poin persen**, sesuai kenaikan terukur 13,04 − 4,91 = **8,13 poin**. Persentase `docker stats` memakai denominator satu core, sehingga angkanya mendekati 50%.

### Pertanyaan lanjutan

1. **Atribusi per container**: `topk(3, container:cpu_usage_cores:rate1m)` menempatkan `load-generator` di urutan pertama (0,5) jauh di atas `registration-api` (0,067) dan `auth-service` (0,063).
2. **Kesesuaian angka**: kenaikan host (8,13 poin) setara batas 0,5 core dibagi 6 vCPU.
3. **Korelasi waktu**: kenaikan dimulai saat container dijalankan dan kembali ke baseline (4,7%) setelah dihentikan.
4. **Konfirmasi independen**: `docker stats` menunjukkan 48% untuk container yang sama.

## Screenshot (Bukti)

![CPU host dan container selama beban](images/nomor-16a.png)

![topk, docker stats, alert, dan kondisi setelah stop](images/nomor-16b.png)

![Dashboard Grafana: lonjakan CPU load-generator](images/web-grafana-dashboard.png)
