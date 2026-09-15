#!/usr/bin/env bash
# =============================================================================
#  Workshop DevOps - Praktikum 1
#  Penetapan Baseline Laboratorium DevSecOps
#
#  Skrip ini menjalankan ulang seluruh langkah Praktikum 1 pada host Linux
#  mana pun dan menghasilkan artefak bukti beserta identitas digest-nya.
#  Penggunaan: bash baseline-praktikum-01.sh
# =============================================================================
set -euo pipefail

LAB="${HOME}/workshop-devops/praktikum-01/devsecops-lab"

echo "==> [1/7] Membentuk struktur direktori kerja"
mkdir -p "${LAB}"/{app,policy,reports,sbom,keys}
cd "${LAB}"
pwd && ls -l

echo "==> [2/7] Verifikasi identitas pengguna dan akses daemon"
id
grep -E '^(PRETTY_NAME|VERSION_CODENAME)=' /etc/os-release
uname -srmo
nproc

echo "==> [3/7] Perekaman versi komponen rantai kerja"
docker version
docker compose version
git --version
openssl version
curl --version

echo "==> [4/7] Inspeksi konfigurasi keamanan Docker daemon"
docker info --format '{{json .SecurityOptions}}'
docker info --format 'StorageDriver={{.Driver}} CgroupDriver={{.CgroupDriver}} CgroupVersion={{.CgroupVersion}}'
docker system df

echo "==> [5/7] Pengerasan izin direktori sensitif"
chmod 700 reports sbom keys
cat > .gitignore <<'GITIGNORE'
reports/
sbom/
keys/
*.env
*.pem
*.key
GITIGNORE
ls -ld app policy reports sbom keys

echo "==> [6/7] Pembentukan artefak baseline dan digest"
{
  echo "# Baseline Laboratorium DevSecOps - Praktikum 1"
  echo "tanggal      : $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
  echo "host         : $(hostname)"
  echo "pengguna     : $(id -un) (uid=$(id -u))"
  echo "os           : $(. /etc/os-release; echo "${PRETTY_NAME}")"
  echo "kernel       : $(uname -sr)"
  echo "arsitektur   : $(uname -m)"
  echo "cpu          : $(nproc) vCPU"
  echo "docker       : $(docker version --format '{{.Server.Version}}')"
  echo "api          : $(docker version --format '{{.Server.APIVersion}}')"
  echo "compose      : $(docker compose version --short)"
  echo "git          : $(git --version | awk '{print $3}')"
  echo "openssl      : $(openssl version | awk '{print $2}')"
  echo "curl         : $(curl --version | head -1 | awk '{print $2}')"
  echo "storagedrv   : $(docker info --format '{{.Driver}}')"
  echo "cgroup       : v$(docker info --format '{{.CgroupVersion}}') driver=$(docker info --format '{{.CgroupDriver}}')"
  echo "secopts      : $(docker info --format '{{json .SecurityOptions}}')"
} | tee reports/baseline-versions.txt

sha256sum reports/baseline-versions.txt | tee reports/baseline-versions.sha256

echo "==> [7/7] Pengikatan bukti pada version control"
if [ ! -d .git ]; then
  git init -q -b main
  git add .gitignore
  git commit -q -m "chore(lab): inisialisasi baseline laboratorium DevSecOps praktikum 1"
fi
git log --oneline -n 1
git status --short --branch

echo
echo "Baseline selesai. Direktori kerja: ${LAB}"
