# Nomor 14 — Counter dan `rate()`

## Pertanyaan

**Demonstrasi:** Di Prometheus Graph, jalankan `node_cpu_seconds_total` mentah, lalu `rate(node_cpu_seconds_total[5m])`. Jelaskan perbedaan kedua grafik.

**Pertanyaan lanjutan:** Sesaat setelah stack dinyalakan, query `rate(...[5m])` kosong. Mengapa?

## Jawaban

### Demonstrasi

| Kueri | Hasil | Makna |
|---|---|---|
| `node_cpu_seconds_total{mode="idle"}` (cpu 0) | 901,58 → 915,86 dalam 15 detik | Counter kumulatif detik idle sejak boot, selalu naik |
| `rate(node_cpu_seconds_total{mode="idle"}[5m])` | 0,952–0,958 per CPU | Laju per detik: CPU idle sekitar 95% |

Grafik counter berbentuk tangga yang terus naik (sekitar 3,5k → 3,8k), sehingga tidak dapat dibaca langsung sebagai beban. Grafik `rate()` mendatar di sekitar 0,92 dan menunjukkan proporsi waktu idle per detik. Kenaikan 14,28 detik idle dalam 15 detik setara 0,95, sama dengan hasil `rate()`. Host memiliki 6 series CPU (6 vCPU).

### Pertanyaan lanjutan

`rate()` memerlukan **minimal dua sampel** di dalam jendela. Dengan `scrape_interval` 15 detik, jendela belum terisi sampel yang cukup tepat setelah stack dinyalakan. Hal ini dibuktikan dengan `rate(...[10s])` (jendela lebih pendek dari dua kali interval) yang menghasilkan `series = 0`, sedangkan `rate(...[5m])` terisi setelah Prometheus berjalan 820 detik.

## Screenshot (Bukti)

![Counter mentah, rate 5m, dan rate 10s kosong](images/nomor-14.png)

![Grafik counter node_cpu_seconds_total](images/web-prometheus-counter.png)

![Grafik rate node_cpu_seconds_total 5m](images/web-prometheus-rate.png)
