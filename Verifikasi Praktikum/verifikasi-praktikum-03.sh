#!/usr/bin/env bash
# =============================================================================
#  Workshop DevOps - Praktikum 3 (Network, Volume, Bind Mount, tmpfs, Compose)
#  Menjalankan ulang seluruh langkah yang menjadi bukti pada laporan.
#  Pemakaian: bash verifikasi-praktikum-03.sh
# =============================================================================
set -euo pipefail
LAB="${HOME}/workshop-devops/praktikum-03/docker-lab"
mkdir -p "${LAB}"/{app,html} && cd "${LAB}"

echo "==> [1/5] User-defined bridge dan resolusi nama antarcontainer"
docker network rm lab-net >/dev/null 2>&1 || true
docker network create --driver bridge --subnet 172.20.0.0/16 lab-net
docker network ls
docker network inspect lab-net -f '{{.Name}} {{.Driver}} {{(index .IPAM.Config 0).Subnet}} gw={{(index .IPAM.Config 0).Gateway}}'
docker run -d --name server-a --network lab-net nginx:1.26-alpine
docker run -d --name server-b --network lab-net nginx:1.26-alpine
docker exec server-a ping -c 3 server-b
docker network inspect lab-net -f '{{range .Containers}}{{.Name}}={{.IPv4Address}} {{end}}'
docker rm -f server-a server-b

echo "==> [2/5] Volume, pencadangan, dan tmpfs"
docker volume create data-vol
docker volume ls
docker volume inspect data-vol -f '{{.Name}} {{.Driver}} {{.Mountpoint}}'
docker rm -f writer >/dev/null 2>&1 || true
docker run -d --name writer -v data-vol:/app/data alpine:3.20 \
    sh -c 'while true; do date >> /app/data/log.txt; sleep 5; done'
sleep 15
docker rm -f writer
docker run --rm -v data-vol:/data alpine:3.20 tail -3 /data/log.txt
docker run --rm -v data-vol:/source:ro -v "$(pwd)":/backup alpine:3.20 \
    tar czf /backup/data-vol-backup.tar.gz -C /source .
ls -lh data-vol-backup.tar.gz
docker run --rm --tmpfs /cache:rw,size=16m alpine:3.20 df -h /cache | tail -1

echo "==> [3/5] Penyusunan stack tiga lapis"
cat > html/index.html <<'HTML'
<!doctype html>
<html lang="id"><head><meta charset="utf-8"><title>Lab Compose PENS</title></head>
<body><h1>Stack web-app-db aktif</h1><p>Praktikum 3 Workshop DevOps</p></body></html>
HTML
cat > nginx.conf <<'CONF'
server {
    listen 80;
    location / { root /usr/share/nginx/html; index index.html; }
    location /api/ { proxy_pass http://app:5000/; }
}
CONF
cat > app/requirements.txt <<'REQ'
flask==3.0.3
psycopg2-binary==2.9.9
REQ
cat > app/app.py <<'PY'
import os
import psycopg2
from flask import Flask, jsonify

app = Flask(__name__)

def db_conn():
    return psycopg2.connect(
        host=os.environ["DB_HOST"], dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"], password=os.environ["DB_PASS"])

@app.get("/health")
def health():
    with db_conn() as c, c.cursor() as cur:
        cur.execute("SELECT version();")
        return jsonify(status="ok", database=cur.fetchone()[0].split(",")[0])

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
PY
cat > app/Dockerfile <<'DF'
FROM python:3.12-alpine
WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .
USER 10001:10001
EXPOSE 5000
CMD ["python", "app.py"]
DF
cat > compose.yaml <<'YML'
services:
  web:
    image: nginx:1.26-alpine
    ports:
      - "127.0.0.1:8080:80"
    volumes:
      - ./html:/usr/share/nginx/html:ro
      - ./nginx.conf:/etc/nginx/conf.d/default.conf:ro
    networks: [frontend]
    depends_on: [app]
    read_only: true
    tmpfs: ["/var/cache/nginx", "/var/run"]
  app:
    build: ./app
    environment:
      DB_HOST: db
      DB_NAME: labdb
      DB_USER: labuser
      DB_PASS: labpass123
    networks: [frontend, backend]
    depends_on:
      db:
        condition: service_healthy
  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: labdb
      POSTGRES_USER: labuser
      POSTGRES_PASSWORD: labpass123
    volumes:
      - pg-data:/var/lib/postgresql/data
    networks: [backend]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U labuser -d labdb"]
      interval: 5s
      timeout: 5s
      retries: 5
volumes:
  pg-data:
networks:
  frontend:
  backend:
YML
sed -n '1,16p' compose.yaml
docker compose config --quiet && echo "exit code: $?"
docker compose config --services

echo "==> [4/5] Menjalankan stack dan memeriksa healthcheck"
docker compose up -d
docker compose ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
docker compose logs db --tail 3

echo "==> [5/5] Verifikasi fungsional, isolasi port, dan lifecycle"
curl -s http://127.0.0.1:8080 | tail -2
curl -s http://127.0.0.1:8080/api/health; echo
set +e; curl -s -m 3 http://127.0.0.1:5432; echo "exit=$?"; set -e
docker compose down
docker volume ls --filter name=docker-lab

echo
echo "Praktikum 3 selesai. Direktori kerja: ${LAB}"
echo "Catatan: 'docker compose down -v' akan MENGHAPUS volume pg-data beserta datanya."
