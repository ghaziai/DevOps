#!/usr/bin/env bash
# =============================================================================
#  Workshop DevOps - Praktikum 5 (Database Service di Docker: PostgreSQL)
#  Menjalankan ulang seluruh langkah yang menjadi bukti pada laporan.
#  Pemakaian: bash verifikasi-praktikum-05.sh
# =============================================================================
set -euo pipefail
LAB="${HOME}/workshop-devops/praktikum-05/db-lab"
mkdir -p "${LAB}"/{init,backup}
cd "${LAB}"

echo "==> [1/6] Penyusunan init script, berkas .env, dan model Compose"
cat > init/01-schema.sql <<'SQL'
CREATE TABLE IF NOT EXISTS students (
  id         SERIAL PRIMARY KEY,
  nrp        VARCHAR(20) UNIQUE NOT NULL,
  name       TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT now()
);

INSERT INTO students(nrp, name) VALUES
  ('3126640065', 'Muhammad Ghazi Al Ghifari'),
  ('3126640066', 'Mahasiswa Dua')
ON CONFLICT DO NOTHING;
SQL
cat > init/02-roles.sql <<'SQL'
CREATE ROLE app_ro LOGIN PASSWORD 'ro_lab_2026';
GRANT CONNECT ON DATABASE labdb TO app_ro;
GRANT USAGE ON SCHEMA public TO app_ro;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_ro;
SQL
cat > .env.example <<'ENV'
POSTGRES_DB=labdb
POSTGRES_USER=labuser
POSTGRES_PASSWORD=ganti-di-file-.env-lokal
ENV
[ -f .env ] || cat > .env <<'ENV'
POSTGRES_DB=labdb
POSTGRES_USER=labuser
POSTGRES_PASSWORD=labpass123
ENV
cat > compose.yaml <<'YML'
services:
  postgres-db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      PGDATA: /var/lib/postgresql/data/pgdata
    ports:
      - "127.0.0.1:5432:5432"
    volumes:
      - pg-data:/var/lib/postgresql/data
      - ./init:/docker-entrypoint-initdb.d:ro
      - ./backup:/backup
    networks: [db-net]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}"]
      interval: 5s
      timeout: 5s
      retries: 5
  pgadmin:
    image: dpage/pgadmin4:8.12
    environment:
      PGADMIN_DEFAULT_EMAIL: admin@pens.ac.id
      PGADMIN_DEFAULT_PASSWORD: ${PGADMIN_PASSWORD:-admin123}
      PGADMIN_LISTEN_PORT: 5050
    ports:
      - "127.0.0.1:5050:5050"
    networks: [db-net]
    depends_on:
      postgres-db:
        condition: service_healthy
volumes:
  pg-data:
networks:
  db-net:
YML
printf '%s\n' '.env' 'backup/' '*.dump' > .gitignore
sed -n "2,20p" compose.yaml
cat init/01-schema.sql
docker compose config --quiet && echo "exit code: $?"

echo "==> [2/6] Menjalankan stack dan memeriksa eksekusi init script"
docker compose up -d
docker compose ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'
docker compose logs postgres-db | grep -E "initdb.d|ready to accept" || true

echo "==> [3/6] Menguji sifat inisialisasi (init hanya jalan saat data kosong)"
docker compose restart postgres-db >/dev/null
sleep 5
docker compose logs postgres-db --tail 5 | grep -E "Skipping initialization|ready to accept" || true

echo "==> [4/6] Verifikasi skema dan pengujian constraint"
dpsql() { docker compose exec -T postgres-db psql -U labuser -d labdb "$@"; }
dpsql -c '\dt'
dpsql -c "SELECT id, nrp, name FROM students ORDER BY id;"
set +e
dpsql -c "INSERT INTO students(nrp, name) VALUES ('3126640065', 'Duplikat NRP');"
dpsql -c "INSERT INTO students(nrp, name) VALUES ('3126640067', NULL);"

echo "==> [5/6] Uji least privilege pada peran app_ro"
docker compose exec -T postgres-db psql -U app_ro -d labdb -c "SELECT count(*) FROM students;"
docker compose exec -T postgres-db psql -U app_ro -d labdb \
  -c "INSERT INTO students(nrp,name) VALUES ('3126640099','Uji Tulis');"
set -e
dpsql -c "SELECT grantee, privilege_type FROM information_schema.role_table_grants
    WHERE table_name='students' AND privilege_type IN ('SELECT','INSERT','DELETE')
    ORDER BY grantee, privilege_type;"

echo "==> [6/6] Backup, digest, dan uji restore ke database terpisah"
docker compose exec -T postgres-db pg_dump -U labuser -d labdb -Fc -f /backup/labdb.dump
echo "exit code: $?"
ls -lh backup/labdb.dump && sha256sum backup/labdb.dump
docker compose exec -T postgres-db dropdb -U labuser --if-exists labdb_restore
docker compose exec -T postgres-db createdb -U labuser labdb_restore
docker compose exec -T postgres-db pg_restore -U labuser -d labdb_restore --no-owner /backup/labdb.dump
echo "exit code: $?"
docker compose exec -T postgres-db psql -U labuser -d labdb_restore \
  -c "SELECT count(*) AS baris, max(created_at) AS data_terakhir FROM students;"

echo
echo "Praktikum 5 selesai. Direktori kerja: ${LAB}"
echo "Bersihkan dengan 'docker compose down' (volume pg-data tetap ada)."
echo "PERINGATAN: 'docker compose down -v' menghapus volume beserta seluruh data basis data."
