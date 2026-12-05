# Nomor 13 — Status Target dan Makna `up`

## Pertanyaan

**Demonstrasi:** Tunjukkan halaman Targets atau `curl -fsS http://127.0.0.1:9090/api/v1/targets`, lalu jalankan `./scripts/verify-stack.sh`. Jelaskan arti `up = 1`.

**Pertanyaan lanjutan:** Sebutkan satu kondisi ketika semua target UP tetapi pengguna terdampak, dan metric apa yang akan menunjukkannya.

## Jawaban

### Demonstrasi

| Job | Scrape URL | Health | Durasi scrape |
|---|---|---|---|
| cadvisor | `http://cadvisor:8080/metrics` | up | 0,183 s |
| node-exporter | `http://node-exporter:9100/metrics` | up | 0,025 s |
| prometheus | `http://prometheus:9090/metrics` | up | 0,008 s |

Kueri `up` menghasilkan 3 series bernilai `1`. `verify-stack.sh` memberi `[PASS]` untuk kesiapan Prometheus dan Grafana, minimal tiga target up, validitas PromQL, `promtool check config`, dan diakhiri `[PASS] Verifikasi dasar stack selesai.`

`up = 1` berarti **scrape terakhir berhasil**: Prometheus dapat menghubungi endpoint, menerima HTTP 200, dan mem-parsing metrik. Nilai ini tidak menyatakan bahwa aplikasi berfungsi benar bagi pengguna.

### Pertanyaan lanjutan

Kondisi: dependensi verifikasi pada Portal PMB mengalami timeout (Nomor 22). Seluruh container `Up/healthy` dan target `up = 1`, tetapi pendaftaran berakhir `FAILED` dengan `VERIFY-TIMEOUT`.

Metrik yang menunjukkan dampak adalah metrik sisi aplikasi, misalnya rasio galat (`rate(http_requests_total{status=~"5.."}[5m])`), latensi persentil (`histogram_quantile(0.95, ...)`), atau jumlah transaksi gagal per menit. Metrik `up` dan metrik host tidak menangkap kegagalan fungsi bisnis.

## Screenshot (Bukti)

![Daftar target dan nilai up](images/nomor-13a.png)

![Hasil verify-stack.sh](images/nomor-13b.png)

![Halaman Targets Prometheus](images/web-prometheus-targets.png)
