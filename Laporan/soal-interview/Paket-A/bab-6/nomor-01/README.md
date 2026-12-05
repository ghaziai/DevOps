# Nomor 1 — Alur Log End-to-End

## Pertanyaan

**Demonstrasi:** Jalankan `docker compose ps --all`, lalu jelaskan perjalanan satu baris log dari generator sampai tersimpan di PostgreSQL.

**Pertanyaan lanjutan:** Apa yang terjadi jika `fluentd-address` diganti menjadi `fluent-bit:24224`?

## Jawaban

### Demonstrasi

Status layanan: `postgres-db` **Up (healthy)**, `fluent-bit` **Up** dengan port `127.0.0.1:2020` dan `127.0.0.1:24224`, sedangkan tiga generator berstatus **Exited (0)** karena selesai setelah mencetak 20 baris.

Alur satu baris log:

```text
generator (stdout JSON) → Docker Engine, logging driver fluentd (127.0.0.1:24224, tag docker.{{.Name}})
→ Fluent Bit input forward → buffer filesystem (storage.type filesystem)
→ output pgsql → tabel logs.fluentbit (tag, time, data JSONB)
```

Pengiriman dilakukan oleh daemon Docker, bukan oleh container. Konfigurasi driver pada `compose.yaml`: `fluentd-address: "127.0.0.1:24224"`, `fluentd-async: "true"`, `tag: "docker.{{.Name}}"`.

### Pertanyaan lanjutan

Alamat `fluentd-address` diselesaikan oleh **daemon Docker di host**, bukan oleh DNS jaringan Compose, sehingga nama layanan `fluent-bit` tidak dikenal.

| Pengujian | Hasil |
|---|---|
| `fluentd-async=false` | Container gagal dibuat: `failed to initialize logging driver: dial tcp: lookup fluent-bit on 10.255.255.254:53: no such host` |
| `fluentd-async=true` | Container berjalan dan mencetak `hi`, tetapi log tidak pernah sampai ke Fluent Bit |

Pada mode asinkron (yang dipakai lab), kegagalan tidak terlihat sehingga log dapat hilang tanpa peringatan.

## Screenshot (Bukti)

![Status layanan, konfigurasi driver, dan uji fluent-bit:24224](images/nomor-01.png)
