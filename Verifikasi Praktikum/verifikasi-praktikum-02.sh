#!/usr/bin/env bash
# =============================================================================
#  Workshop DevOps - Praktikum 2 (Konsep Container dan Instalasi Docker)
#  Menjalankan ulang seluruh langkah yang menjadi bukti pada laporan.
#  Pemakaian: bash verifikasi-praktikum-02.sh
# =============================================================================
set -euo pipefail
LAB="${HOME}/workshop-devops/praktikum-02/docker-lab/custom-web"
mkdir -p "${LAB}" && cd "${LAB}"

echo "==> [1/5] Verifikasi pemasangan Docker resmi dan akses non-root"
dpkg -l | grep -E 'docker-ce|containerd|compose-plugin|buildx' | awk '{print $2, $3}'
id -nG
docker compose version

echo "==> [2/5] Penarikan image dan identitas digest"
docker pull nginx:1.26-alpine
docker images
docker image inspect nginx:1.26-alpine -f '{{.Id}} {{.Os}}/{{.Architecture}}'

echo "==> [3/5] Menjalankan container dan verifikasi pemetaan port"
docker rm -f web-public >/dev/null 2>&1 || true
docker run -d --name web-public -p 127.0.0.1:8080:80 nginx:1.26-alpine
sleep 2
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
curl -s -i http://localhost:8080 | head -5
docker logs --tail 4 web-public
docker inspect web-public -f 'user=[{{.Config.User}}] ro_rootfs={{.HostConfig.ReadonlyRootfs}}'

echo "==> [4/5] Penyusunan Dockerfile dan pembangunan image"
cat > index.html <<'HTML'
<!doctype html>
<html lang="id"><head><meta charset="utf-8"><title>Docker Lab PENS</title></head>
<body><h1>Docker Lab PENS</h1><p>Container berhasil berjalan.</p></body></html>
HTML
cat > Dockerfile <<'DF'
FROM nginx:1.26-alpine
LABEL maintainer="ghazi@student.pens.ac.id"
COPY index.html /usr/share/nginx/html/index.html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
DF
printf '%s\n' '.git' '*.md' 'reports/' > .dockerignore
ls -la
cat Dockerfile
cat .dockerignore
docker build -t pens-web:1.0 .
docker images --format 'table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}'
docker history pens-web:1.0 --format "table {{.CreatedBy}}\t{{.Size}}" | head -4

echo "==> [5/5] Verifikasi fungsional dan identitas proses"
docker rm -f pens-app >/dev/null 2>&1 || true
docker run -d --name pens-app -p 127.0.0.1:9090:80 pens-web:1.0
sleep 2
curl -s http://localhost:9090
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
docker exec pens-app id
docker rm -f web-public pens-app

echo
echo "Praktikum 2 selesai. Direktori kerja: ${LAB}"
