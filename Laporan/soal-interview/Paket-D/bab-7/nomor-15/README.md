# Nomor 15 — Recording Rule CPU Host

## Pertanyaan

**Demonstrasi:** Tunjukkan definisi `instance:node_cpu_utilisation:ratio_rate5m` di `recording-rules.yml`, lalu hitung hal yang sama secara manual dengan `100 - avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100`. Bandingkan hasilnya.

**Pertanyaan lanjutan:** Jika hasil manual dan rule berbeda sedikit, apa saja penyebab yang mungkin?

## Jawaban

### Demonstrasi

Definisi rule (baris 5–9):

```yaml
- record: instance:node_cpu_utilisation:ratio_rate5m
  expr: |
    1 - avg by (instance) (
      rate(node_cpu_seconds_total{mode="idle"}[5m])
    )
```

`scrape_interval` dan `evaluation_interval` masing-masing 15 detik.

| Pengukuran | Rule × 100 | Manual |
|---|---|---|
| Pertama | 18,597 | 20,037 |
| Setelah 20 detik | 12,056 | 12,061 |

Keduanya menghitung hal yang sama (persentase CPU tidak idle). Pada pengukuran kedua selisihnya 0,005 poin.

### Pertanyaan lanjutan

1. **Waktu evaluasi berbeda**: nilai rule adalah hasil evaluasi terakhir (hingga 15 detik lalu), sedangkan kueri manual dihitung saat itu juga. Selisih membesar saat beban berubah cepat; pengukuran pertama dilakukan tidak lama setelah load test.
2. **Penyelarasan jendela**: jendela `[5m]` berakhir pada timestamp berbeda sehingga sampel yang tercakup berbeda.
3. **Pengelompokan**: rule memakai `avg by (instance)`, manual memakai `avg` tanpa label; hasil berbeda bila ada lebih dari satu instance.
4. Scrape yang terlewat atau tertunda, serta pembulatan floating point.

## Screenshot (Bukti)

![Definisi rule, interval, dan perbandingan rule dengan manual](images/nomor-15.png)

![Halaman Rules Prometheus](images/web-prometheus-rules.png)
