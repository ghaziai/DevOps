# Nomor 11 — Arsitektur dan Exposure Stack

## Pertanyaan

**Demonstrasi:** Jalankan `docker compose ps` dan `ss -lntp`. Jelaskan port mana yang terbuka ke host dan bagaimana Prometheus menjangkau exporter.

**Pertanyaan lanjutan:** Mengapa cAdvisor memakai `privileged: true`, dan di mesin seperti apa itu tidak boleh dijalankan?

## Jawaban

### Demonstrasi

| Layanan | Port | Terbuka ke host |
|---|---|---|
| prometheus | `127.0.0.1:9090->9090/tcp` | Ya, hanya localhost |
| grafana | `127.0.0.1:3000->3000/tcp` | Ya, hanya localhost |
| node-exporter | `9100/tcp` | Tidak |
| cadvisor | `8080/tcp` | Tidak |

`ss -lntp` hanya menampilkan `127.0.0.1:9090` dan `127.0.0.1:3000`.

Prometheus menjangkau exporter melalui jaringan Compose `bab7-monitoring-net` dengan nama layanan sesuai `prometheus.yml` (`node-exporter:9100`, `cadvisor:8080`). Buktinya, `wget` dari dalam container Prometheus ke `http://node-exporter:9100/metrics` berhasil (`node_arp_entries`, `node_boot_time_seconds`), sedangkan akses dari host ke `127.0.0.1:9100` gagal (`http=000`).

### Pertanyaan lanjutan

cAdvisor membaca statistik seluruh container dari cgroup, `/sys`, `/var/lib/docker`, dan perangkat blok host (`/:/rootfs:ro`, `/var/run`). Akses ini memerlukan hak setara root di host, sehingga dijalankan `privileged: true`.

Tidak boleh dijalankan di:

- host bersama atau multi-tenant, karena container privileged yang disusupi berarti host ikut dikuasai;
- server produksi yang memproses data sensitif tanpa pembatasan tambahan;
- lingkungan dengan kebijakan yang melarang container privileged (misalnya Kubernetes dengan Pod Security *restricted*).

Alternatifnya adalah mount dan capability minimum, atau memakai cAdvisor bawaan kubelet.

## Screenshot (Bukti)

![Port, jalur scrape, dan konfigurasi privileged cAdvisor](images/nomor-11.png)
