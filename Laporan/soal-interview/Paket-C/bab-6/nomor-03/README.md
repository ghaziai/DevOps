# Nomor 3 — Konfigurasi Output PostgreSQL

## Pertanyaan

**Demonstrasi:** Tunjukkan `fluent-bit/fluent-bit.conf` dan hasil `SHOW search_path` sebagai `fluentbit_user`. Jelaskan bagaimana Fluent Bit tahu record harus ditulis ke schema `logs`.

**Pertanyaan lanjutan:** Muncul galat `relation fluentbit does not exist`. Apa saja yang Anda periksa?

## Jawaban

### Demonstrasi

Blok `[OUTPUT]` pgsql: `Host postgres-db`, `Port 5432`, `User ${FLUENTBIT_DB_USER}`, `Password ${FLUENTBIT_DB_PASSWORD}`, `Database ${POSTGRES_DB}`, `Table fluentbit`, `storage.total_limit_size 256M`. Tidak ada nama schema.

Sebagai `fluentbit_user`: `search_path = logs, public`, `current_schema = logs`. Pengaturan role: `setconfig = {"search_path=logs, public"}`, berasal dari skrip init `init/01-init-logging.sh` baris 54 (`ALTER ROLE %I IN DATABASE %I SET search_path TO logs, public`).

Fluent Bit hanya menulis ke tabel `fluentbit`. PostgreSQL yang menentukan schema melalui `search_path` milik role `fluentbit_user`, sehingga nama tak berkualifikasi `fluentbit` diselesaikan menjadi `logs.fluentbit`.

### Pertanyaan lanjutan

Urutan pemeriksaan:

1. `SHOW search_path;` sebagai `fluentbit_user`: apakah masih `logs, public`.
2. `\dt logs.*`: apakah tabel ada dan berada di schema `logs`.
3. Nilai `Database` di `[OUTPUT]` sama dengan `POSTGRES_DB`.
4. `User` benar dan memiliki `USAGE` pada schema `logs` (`\dn+ logs`).
5. Skrip init hanya berjalan saat data directory kosong; volume lama tidak diinisialisasi ulang. Perbaikan dilakukan dengan migrasi SQL, bukan menghapus volume.

## Screenshot (Bukti)

![Output pgsql, search_path, dan setconfig role](images/nomor-03.png)
