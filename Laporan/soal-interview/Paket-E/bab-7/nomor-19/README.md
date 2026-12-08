# Nomor 19 — Cardinality dan Storage TSDB

## Pertanyaan

**Demonstrasi:** Jalankan `curl -fsS http://127.0.0.1:9090/api/v1/status/tsdb` atau buka Status → TSDB, lalu tunjukkan metric dengan series terbanyak di lab Anda.

**Pertanyaan lanjutan:** Label cAdvisor mana yang layak dipertahankan, dan mana yang sebaiknya dibuang?

## Jawaban

### Demonstrasi

Head TSDB: `numSeries = 5738`, `numLabelPairs = 1370`, `chunkCount = 5807`.

| Metric dengan series terbanyak | Series |
|---|---|
| `container_tasks_state` | 240 |
| `container_memory_failures_total` | 192 |
| `container_fs_writes_total` | 114 |
| `container_fs_reads_total` | 114 |
| `container_blkio_device_usage_total` | 86 |

| Label dengan nilai unik terbanyak | Nilai |
|---|---|
| `__name__` | 693 |
| `le` | 88 |
| `device` | 87 |
| `handler` | 63 |
| `collector` | 49 |
| `id` | 48 |

Series per job: cadvisor **3.695**, prometheus 852, node-exporter 803. Jumlah `id` cgroup unik: 44. Ukuran `/prometheus`: 8,3 MB. Seluruh metric teratas berasal dari cAdvisor. Halaman Status → TSDB pada pengamatan berikutnya menunjukkan 7.740 series karena series container dari pengujian lanjutan ikut bertambah.

### Pertanyaan lanjutan

**Dipertahankan**: `name` (nama container, dipakai kueri dan alert), `job`, `instance`, dan `image` bila diperlukan.

**Dibuang atau disaring** melalui `metric_relabel_configs`:

- `id`: jalur cgroup panjang yang berubah setiap container dibuat ulang (44 nilai di lab ini), penyebab utama pertumbuhan series;
- `device` dan `interface` pada metrik disk dan jaringan yang tidak dipakai;
- metric berat yang tidak dipakai dashboard maupun alert: `container_tasks_state`, `container_memory_failures_total`, metrik `container_fs_*` per perangkat.

Label yang nilainya terus berubah (ID unik, path, timestamp) adalah sumber ledakan cardinality.

## Screenshot (Bukti)

![Statistik TSDB dan metric teratas](images/nomor-19a.png)

![Series per job, jumlah id cgroup, dan ukuran TSDB](images/nomor-19b.png)

![Halaman Status TSDB Prometheus](images/web-prometheus-tsdb.png)
