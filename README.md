# Laporan Praktikum DevSecOps

|           |                                               |
| --------- | --------------------------------------------- |
| Nama      | Muhammad Ghazi Al Ghifari                     |
| NIM       | 3126640065                                    |
| Kelas     | RPL Teknik Informatika B                      |
| Institusi | Politeknik Elektronika Negeri Surabaya (PENS) |

## Ringkasan

Repositori ini berisi laporan praktikum DevSecOps Bab 1–9 beserta materi dari dosen.
Praktikum dijalankan di Ubuntu (WSL 2) dengan Docker Engine. Tiap bab punya satu folder di `Laporan/` yang berisi laporan Markdown dan folder `images/` untuk gambar buktinya.

- Bab 1–5: fondasi DevSecOps, Docker, network dan volume, web service, serta database PostgreSQL.
- Bab 6–7: centralized logging (Fluent Bit + PostgreSQL) dan monitoring (Prometheus + Grafana).
- Bab 8–9: container hardening dengan Trivy dan private registry, serta IAM dengan Keycloak (OIDC, PKCE, RBAC).

## Tabel Relasi Tugas dan Laporan

| Modul | Topik                                             | Lokasi          | Dokumen                                                                                                                                                                                                                | Keterangan                                                                                     |
| ----- | ------------------------------------------------- | --------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Bab 1 | Fondasi teoretis dan kerangka kerja               | `Laporan/bab1/` | [MD](Laporan/bab1/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20FONDASI%20TEORETIS%20DAN%20KERANGKA%20KERJA.md) · [gambar](Laporan/bab1/images/)                              | Baseline versi, repositori Git lab, dan kerangka DevSecOps.                                    |
| Bab 2 | Konsep container dan instalasi Docker             | `Laporan/bab2/` | [MD](Laporan/bab2/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20KONSEP%20CONTAINER%20DAN%20INSTALASI%20DOCKER.md) · [gambar](Laporan/bab2/images/)                            | Docker Engine di WSL 2, image `pens-web:1.0`, batas memori container.                          |
| Bab 3 | Docker network, volume, dan Compose               | `Laporan/bab3/` | [MD](Laporan/bab3/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20DOCKER%20NETWORK%20VOLUME%20DAN%20COMPOSE.md) · [gambar](Laporan/bab3/images/)                                | Stack `docker-lab`: network, volume, hardening, backup.                                        |
| Bab 4 | Web service: Apache, Nginx reverse proxy, TLS     | `Laporan/bab4/` | [MD](Laporan/bab4/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20WEB%20SERVICE%20CONTAINER%20APACHE%20NGINX%20REVERSE%20PROXY%20DAN%20TLS.md) · [gambar](Laporan/bab4/images/) | Stack web dengan reverse proxy dan TLS.                                                        |
| Bab 5 | Database service: PostgreSQL                      | `Laporan/bab5/` | [MD](Laporan/bab5/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20DATABASE%20SERVICE%20DI%20DOCKER%20POSTGRESQL.md) · [gambar](Laporan/bab5/images/)                            | `db-lab`, skema, role baca-saja `app_ro`, backup `labdb.dump`.                                 |
| Bab 6 | Centralized logging PMB (Fluent Bit + PostgreSQL) | `Laporan/bab6/` | [MD](Laporan/bab6/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20CENTRALIZED%20LOGGING%20PMB%20FLUENT%20BIT%20DAN%20POSTGRESQL.md) · [gambar](Laporan/bab6/images/)            | Enam layanan PMB, log terpusat, analisis insiden `VERIFY-TIMEOUT`.                             |
| Bab 7 | Resource monitoring: Prometheus dan Grafana       | `Laporan/bab7/` | [MD](Laporan/bab7/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20RESOURCE%20MONITORING%20PROMETHEUS%20DAN%20GRAFANA.md) · [gambar](Laporan/bab7/images/)                       | Aturan alert, uji beban, negative test `TargetDown`, integrasi log Bab 6.                      |
| Bab 8 | Container hardening, Trivy, private registry      | `Laporan/bab8/` | [MD](Laporan/bab8/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20CONTAINER%20HARDENING%20TRIVY%20DAN%20PRIVATE%20REGISTRY.md) · [gambar](Laporan/bab8/images/)                 | Mode 700/444, 13 negative test PASS, security gate PASS, push registry, secret tidak tertanam. |
| Bab 9 | IAM: OIDC, PKCE, RBAC Keycloak                    | `Laporan/bab9/` | [MD](Laporan/bab9/3126640065_MUHAMMAD%20GHAZI%20AL%20GHIFARI%20_%20LAPORAN%20PRAKTIKUM%20DEVSECOPS%20-%20IAM%20OIDC%20PKCE%20DAN%20RBAC%20KEYCLOAK.md) · [gambar](Laporan/bab9/images/)                                | Keycloak + Flask, PKCE S256, uji RBAC `viewer` dan `admin`.                                    |

## Soal Interview Ujian Praktik Bab 6–7

Jawaban 25 soal ujian praktik (soal: [soal-interview.pdf](Laporan/soal-interview/soal-interview.pdf)) dibagi menjadi lima paket. Setiap soal memiliki satu folder berisi `README.md` (pertanyaan, jawaban, dan screenshot bukti) serta folder `images/`.

| Paket | Bab 6                                                                                                                        | Bab 7                                                                                                                         | Skenario PMB                                                |
| ----- | ---------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| A     | [1](Laporan/soal-interview/Paket-A/bab-6/nomor-01/README.md) · [5](Laporan/soal-interview/Paket-A/bab-6/nomor-05/README.md)  | [13](Laporan/soal-interview/Paket-A/bab-7/nomor-13/README.md) · [17](Laporan/soal-interview/Paket-A/bab-7/nomor-17/README.md) | [21](Laporan/soal-interview/Paket-A/pmb/nomor-21/README.md) |
| B     | [2](Laporan/soal-interview/Paket-B/bab-6/nomor-02/README.md) · [6](Laporan/soal-interview/Paket-B/bab-6/nomor-06/README.md)  | [11](Laporan/soal-interview/Paket-B/bab-7/nomor-11/README.md) · [16](Laporan/soal-interview/Paket-B/bab-7/nomor-16/README.md) | [22](Laporan/soal-interview/Paket-B/pmb/nomor-22/README.md) |
| C     | [3](Laporan/soal-interview/Paket-C/bab-6/nomor-03/README.md) · [8](Laporan/soal-interview/Paket-C/bab-6/nomor-08/README.md)  | [14](Laporan/soal-interview/Paket-C/bab-7/nomor-14/README.md) · [18](Laporan/soal-interview/Paket-C/bab-7/nomor-18/README.md) | [23](Laporan/soal-interview/Paket-C/pmb/nomor-23/README.md) |
| D     | [4](Laporan/soal-interview/Paket-D/bab-6/nomor-04/README.md) · [9](Laporan/soal-interview/Paket-D/bab-6/nomor-09/README.md)  | [12](Laporan/soal-interview/Paket-D/bab-7/nomor-12/README.md) · [15](Laporan/soal-interview/Paket-D/bab-7/nomor-15/README.md) | [24](Laporan/soal-interview/Paket-D/pmb/nomor-24/README.md) |
| E     | [7](Laporan/soal-interview/Paket-E/bab-6/nomor-07/README.md) · [10](Laporan/soal-interview/Paket-E/bab-6/nomor-10/README.md) | [19](Laporan/soal-interview/Paket-E/bab-7/nomor-19/README.md) · [20](Laporan/soal-interview/Paket-E/bab-7/nomor-20/README.md) | [25](Laporan/soal-interview/Paket-E/pmb/nomor-25/README.md) |

## Struktur Direktori

```text
.
├── README.md
├── Laporan/
│   ├── bab1/    (laporan .md dan images/)
│   ├── bab2/    (laporan .md dan images/)
│   ├── bab3/    (laporan .md dan images/)
│   ├── bab4/    (laporan .md dan images/)
│   ├── bab5/    (laporan .md dan images/)
│   ├── bab6/    (laporan .md dan images/)
│   ├── bab7/    (laporan .md dan images/)
│   ├── bab8/    (laporan .md dan images/)
│   ├── bab9/    (laporan .md dan images/)
│   ├── soal-interview/       (soal-interview.pdf dan Paket-A ... Paket-E)
│   └── pmb-devsecops-lab/    (proyek PMB untuk Bab 6)
├── Modul/                    (bab-01.md ... bab-17.md dan assets/)
└── cheatsheets/
```
