#!/usr/bin/env bash
# =============================================================================
#  Workshop DevOps - Praktikum 4 (Web Service Container: Apache, Nginx, TLS)
#  Menjalankan ulang seluruh langkah yang menjadi bukti pada laporan.
#  Pemakaian: bash verifikasi-praktikum-04.sh
# =============================================================================
set -euo pipefail
LAB="${HOME}/workshop-devops/praktikum-04/web-stack"
mkdir -p "${LAB}"/{nginx/conf,apache/conf,sites/site-a,sites/site-b,certs,logs/nginx,app}
cd "${LAB}"

echo "==> [1/5] Penyusunan berkas site, virtual host, dan konfigurasi proxy"
cat > sites/site-a/index.html <<'HTML'
<!doctype html>
<html lang="id"><head><meta charset="utf-8"><title>Site A - Lab PENS</title></head>
<body><h1>site-a.lab</h1><p>Virtual host A disajikan oleh Apache httpd.</p></body></html>
HTML
cat > sites/site-b/index.html <<'HTML'
<!doctype html>
<html lang="id"><head><meta charset="utf-8"><title>Site B - Lab PENS</title></head>
<body><h1>site-b.lab</h1><p>Virtual host B disajikan oleh Apache httpd.</p></body></html>
HTML
cat > apache/conf/vhosts.conf <<'CONF'
ServerName apache-web
<VirtualHost *:80>
    ServerName site-a.lab
    DocumentRoot /usr/local/apache2/htdocs/site-a
</VirtualHost>
<VirtualHost *:80>
    ServerName site-b.lab
    DocumentRoot /usr/local/apache2/htdocs/site-b
</VirtualHost>
CONF
cat > nginx/conf/default.conf <<'CONF'
server {
    listen 80;
    server_name site-a.lab site-b.lab localhost;
    return 301 https://$host:8443$request_uri;
}
server {
    listen 443 ssl;
    http2 on;
    server_name site-a.lab site-b.lab localhost;

    ssl_certificate     /etc/nginx/certs/lab.crt;
    ssl_certificate_key /etc/nginx/certs/lab.key;
    ssl_protocols       TLSv1.2 TLSv1.3;

    add_header Strict-Transport-Security "max-age=31536000" always;
    add_header X-Content-Type-Options "nosniff" always;
    client_max_body_size 2m;

    location / {
        proxy_pass http://apache-web:80;
        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_connect_timeout 3s;
        proxy_read_timeout    10s;
    }
    location /api/ {
        proxy_pass http://flask-app:5000/;
        proxy_set_header Host              $host;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
CONF
cat > app/app.py <<'PY'
from flask import Flask, jsonify, request

app = Flask(__name__)

@app.get("/health")
def health():
    return jsonify(status="ok",
                   upstream="flask-app",
                   proto=request.headers.get("X-Forwarded-Proto"),
                   client=request.headers.get("X-Real-IP"))

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
PY
printf 'flask==3.0.3\n' > app/requirements.txt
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
  proxy:
    image: nginx:1.26-alpine
    ports:
      - "127.0.0.1:8080:80"
      - "127.0.0.1:8443:443"
    volumes:
      - ./nginx/conf:/etc/nginx/conf.d:ro
      - ./certs:/etc/nginx/certs:ro
      - ./logs/nginx:/var/log/nginx
    networks: [web-net, app-net]
    depends_on: [apache-web, flask-app]
  apache-web:
    image: httpd:2.4-alpine
    volumes:
      - ./sites:/usr/local/apache2/htdocs:ro
      - ./apache/conf/vhosts.conf:/usr/local/apache2/conf/extra/vhosts.conf:ro
    command: ["httpd-foreground", "-c", "Include conf/extra/vhosts.conf"]
    networks: [web-net]
  flask-app:
    build: ./app
    networks: [app-net]
networks:
  web-net:
  app-net:
YML
printf '%s\n' 'certs/' 'logs/' '*.key' '*.pem' > .gitignore

echo "==> [2/5] Penerbitan sertifikat self-signed dan pengamanan kunci privat"
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout certs/lab.key -out certs/lab.crt \
  -subj '/CN=site-a.lab/O=PENS Docker Lab' \
  -addext 'subjectAltName=DNS:site-a.lab,DNS:site-b.lab,DNS:localhost'
chmod 600 certs/lab.key && ls -l certs
openssl x509 -in certs/lab.crt -noout -subject -issuer -dates
openssl x509 -in certs/lab.crt -noout -ext subjectAltName
openssl x509 -in certs/lab.crt -noout -fingerprint -sha256
set +e; openssl verify certs/lab.crt; set -e

echo "==> [3/5] Validasi model Compose dan pemetaan jaringan"
sed -n "10,26p" nginx/conf/default.conf
docker compose config --quiet && echo "exit code: $?"
grep -nE "networks: \[|127\.0\.0\.1" compose.yaml

echo "==> [4/5] Menjalankan stack dan uji sintaks konfigurasi aktif"
docker compose up -d --build
docker compose ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
docker compose exec proxy nginx -t

echo "==> [5/5] Verifikasi HTTPS, virtual host, API, dan log"
sleep 3
curl -s -I http://127.0.0.1:8080/ -H "Host: site-a.lab" | head -3
set +e
curl -s https://127.0.0.1:8443/ --resolve site-a.lab:8443:127.0.0.1
set -e
curl -sk https://site-a.lab:8443/ --resolve site-a.lab:8443:127.0.0.1 | tail -2
curl -sk https://site-b.lab:8443/ --resolve site-b.lab:8443:127.0.0.1 | tail -2
curl -skv https://site-a.lab:8443/ --resolve site-a.lab:8443:127.0.0.1 2>&1 \
  | grep -E "SSL connection|subject:|issuer:"
curl -sk https://site-a.lab:8443/api/health --resolve site-a.lab:8443:127.0.0.1; echo
tail -3 logs/nginx/access.log
set +e; curl -s -m 3 http://127.0.0.1:80; echo "exit=$?"
docker compose exec apache-web wget -qO- http://flask-app:5000/health; echo "exit=$?"
set -e
docker compose down

echo
echo "Praktikum 4 selesai. Direktori kerja: ${LAB}"
echo "Catatan: sertifikat self-signed hanya untuk laboratorium; jangan commit certs/ ke repositori."
