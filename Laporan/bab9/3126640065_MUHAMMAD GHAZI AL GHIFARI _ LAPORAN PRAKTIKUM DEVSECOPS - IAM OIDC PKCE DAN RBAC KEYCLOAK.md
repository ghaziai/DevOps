# LAPORAN PRAKTIKUM DEVSECOPS BAB 9

## IAM OIDC PKCE dan RBAC Keycloak

**Disusun Oleh:**  
**MUHAMMAD GHAZI AL GHIFARI**  
NIM. 3126640065  
Kelas: RPL Teknik Informatika B  

**PROGRAM STUDI SARJANA TERAPAN TEKNIK INFORMATIKA**  
**DEPARTEMEN TEKNIK INFORMATIKA DAN KOMPUTER**  
**POLITEKNIK ELEKTRONIKA NEGERI SURABAYA — 2026**

<!-- pagebreak -->

---

| Butir | Isi |
|---|---|
| Nama / NIM / Kelas | Muhammad Ghazi Al Ghifari / 3126640065 / RPL Teknik Informatika B |
| Host / user | `ghazi@pens-devsecops` (Ubuntu WSL2, Docker Engine native di dalam WSL) |
| Direktori kerja | `~/workshop-devops/praktikum-09/iam-lab` (project Compose `ghazi-iam`) |
| Acuan | `bab-09.md` dan `cheatsheets/bab-09-cs.md` (12 blok skrip) |

## 1. Tujuan
Praktikum ini bertujuan menjalankan Keycloak 26.7.2 dengan PostgreSQL 17.11, mengimpor realm `devsecops-lab` sebagai kode (*configuration as code*), menghubungkan aplikasi Flask melalui OIDC Authorization Code Flow dengan PKCE S256, serta membuktikan penerapan RBAC (`viewer` dan `admin`) melalui uji positif dan uji negatif.

## 2. Arsitektur dan identitas

| Komponen | Alamat | Catatan |
|---|---|---|
| Keycloak (`start-dev`) | `http://keycloak.localhost:8180` | **8180, bukan 8080** (lihat §5) |
| Management/readiness | `http://localhost:9000/health/ready` | loopback |
| Flask relying party | `http://localhost:5000` | image `ghazi-iam-flask:1.0` |
| PostgreSQL | `db:5432` di `iam-net` | tanpa port host |
| Admin Keycloak | `ghazi-kcadmin` | password acak di `.env` (600) |

Nama realm, client (`flask-app`), dan akun uji (`mahasiswa1`, `adminlab`) tidak diubah karena divalidasi oleh skrip cheatsheet, sedangkan seluruh password dan secret dibangkitkan secara acak (`openssl rand -hex 24`).

## 3. Hasil pengujian (Tabel IAM-01…14)

| ID | Kontrol | Bukti | Status |
|---|---|---|---|
| IAM-01 | PostgreSQL tanpa port host | `docker compose ps`: `db 5432/tcp` (tidak dipublikasikan) | PASS |
| IAM-02 | Keycloak dan app hanya loopback | `127.0.0.1:8180`, `127.0.0.1:9000`, `127.0.0.1:5000` | PASS |
| IAM-03 | Realm terimpor | tabel `realm`: `devsecops-lab`, `master`; discovery OIDC terbit dengan issuer `…:8180/realms/devsecops-lab` | PASS |
| IAM-04 | Redirect URI eksak | `redirect_uri=http://attacker.invalid/callback` → HTTP 400 | PASS |
| IAM-05 | PKCE S256 wajib | tanpa PKCE dan dengan `plain` ditolak (lihat catatan di bawah) | PASS* |
| IAM-06 | Direct Access Grant mati | password grant → HTTP 400 | PASS |
| IAM-07 | State diverifikasi | `/callback?code=abc&state=acak` tanpa sesi → HTTP 400 | PASS |
| IAM-08 | Viewer boleh membaca | `mahasiswa1` `/viewer` → 200 | PASS |
| IAM-09 | Viewer bukan admin | `mahasiswa1` `/admin` → 403 | PASS |
| IAM-10 | Admin aplikasi | `adminlab` `/viewer` dan `/admin` → 200 | PASS |
| IAM-11 | Token tidak jadi evidence | semua nilai secret/password di `.env` dicari di seluruh `bukti/`: tidak ada yang bocor | PASS |
| IAM-12 | Aplikasi diperkeras | `uid=10001`, `ReadOnly=true`, `CapDrop=["ALL"]`, `Pids=100`, `Memory=268435456`; `touch /should-fail` → *Read-only file system* | PASS |
| IAM-13 | State persisten | `docker compose restart keycloak`, lalu discovery realm tetap tersedia | PASS |
| IAM-14 | Logout dipahami | setelah logout **lokal**, `/login` langsung masuk tanpa password (sesi SSO Keycloak aktif); setelah logout **SSO** + konfirmasi Keycloak, `/login` meminta form lagi | PASS |

\*IAM-05: Keycloak 26.7.2 tidak memberikan respons HTTP 400 sebagaimana ekspektasi cheatsheet, melainkan **HTTP 302 ke redirect URI dengan parameter `error=invalid_request`** (`Missing parameter: code_challenge_method`; untuk metode `plain`: *code challenge method is not matching the configured one*). Mekanisme ini merupakan cara standar OAuth dalam melaporkan galat; permintaan tetap ditolak dan tidak ada *authorization code* yang diterbitkan. Oleh karena itu, skrip `negative-tests.sh` disesuaikan untuk memeriksa *header* `Location` (berkas asli: `scripts/negative-tests.sh.orig-cheatsheet`). Hasilnya 5 PASS dan 0 gagal (`bukti/bab9-reports/negative-tests.txt`).

Bukti mentah: `bukti/bab9-reports/bab9-0{1..8}-*.log`, `openid-configuration.json`, `compose-ps.txt`, `source-sha256.txt`.

## 4. Cara pengujian login (batas bukti)
Login dan RBAC diuji menggunakan **klien skrip** `scripts/rbac_flow.py` (Python `urllib`) yang menjalankan alur lengkap: `/login` → formulir Keycloak → POST kredensial → *callback* → *cookie* sesi. Skrip hanya mencetak status HTTP serta nama pengguna dan role, tanpa menampilkan token. Pengujian **tidak dilakukan melalui browser**, dan Admin Console Keycloak tidak digunakan. Klien uji perlu menerima *cookie* `Secure` pada HTTP *loopback*, karena Keycloak menandai *cookie* dengan `Secure; SameSite=None`. Browser menganggap `*.localhost` sebagai konteks aman, sedangkan `urllib` tidak, sehingga kebijakan *cookie* diatur dengan `secure_protocols=('https','http')`.

## 5. Penyimpangan dari cheatsheet dan temuan

| Item | Perubahan | Alasan |
|---|---|---|
| Port Keycloak | 8080 → **8180** (`KC_HTTP_PORT=8180`, publish `127.0.0.1:8180`, `KC_HOSTNAME`, issuer aplikasi, script uji) | Port 127.0.0.1:8080 dipakai `python -m http.server` Windows. Port dan issuer harus identik di browser dan container, maka semuanya diubah serentak. |
| `compose.yaml` | `internal: true` dihapus dari `iam-net` | Network internal membuat port yang dipublikasikan tidak terjangkau dari host. |
| `app/requirements.txt` | tambah `requests==2.32.5` | Authlib 1.7.2 gagal start (`ModuleNotFoundError: requests`); app restart-loop. Asli: `.orig-cheatsheet`. |
| `app/app.py` | role dibaca dari **access token** yang diverifikasi (JWKS, issuer, `exp`, `azp`, `sub`), bukan dari `userinfo` | Pada Keycloak 26.7.2 claim `realm_access` hanya ada di access token. Kode asli menghasilkan role kosong, sehingga *semua* akun termasuk `adminlab` mendapat 403 (terbukti di `bab9-05`). Asli: `app.py.orig-cheatsheet`. |
| Akun admin server | `kcadmin` → `ghazi-kcadmin` | Identitas. |

**Catatan insiden:** saat mendiagnosis kegagalan PKCE, sebuah perintah `bash -x` menampilkan **client secret `flask-app`** pada keluaran terminal (tidak tersimpan ke berkas bukti; pemeriksaan kebocoran pada folder `bukti/` tidak menemukan nilai tersebut). Meskipun nilai tersebut hanya berlaku pada lingkungan lab lokal, secret tersebut tetap dianggap terekspos. Rotasi secret memerlukan penghapusan volume realm atau perubahan melalui Admin API, dan belum dilakukan agar hasil praktikum tetap terjaga.

## Bukti Gambar Hasil Pengerjaan

Gambar berikut adalah tangkapan layar terminal Ubuntu (WSL) saat menampilkan log hasil praktikum. Perintah dan nama berkas log terlihat di baris pertama tiap gambar.

![](images/bab9-01-up-health-oidc.png)

**Gambar 9.1.** Metadata OpenID Connect realm devsecops-lab (openid-configuration).

![](images/bab9-02-negative-test-oidc.png)

**Gambar 9.2.** Negative test OIDC: tanpa sesi, redirect URI tidak terdaftar, tanpa PKCE, dan direct grant.

![](images/bab9-03-rbac-final.png)

**Gambar 9.3.** Pengujian RBAC akhir: mahasiswa1 (viewer) dan adminlab (admin), logout, dan hardening.

![](images/bab9-04-status-iam.png)

**Gambar 9.4.** Status container stack IAM (app, db, keycloak).


## 6. Analisis
- **Autentikasi berbeda dengan otorisasi.** Akun `mahasiswa1` berhasil login (identitas valid), tetapi akses ke `/admin` menghasilkan 403. Hal ini menunjukkan bahwa keputusan berbasis role ditegakkan pada *resource server* (Flask), bukan pada antarmuka pengguna.
- **Token wajib diverifikasi.** Perbaikan pembacaan role mengharuskan aplikasi membaca *access token*. Oleh karena itu, kode memverifikasi tanda tangan, *issuer*, masa berlaku, dan `azp`, bukan sekadar mendekode JWT, karena menerima token tanpa verifikasi berisiko tinggi.
- **PKCE dan redirect URI saling melengkapi.** Pengujian menunjukkan dua jenis penolakan yang berbeda, yaitu redirect URI yang tidak terdaftar (HTTP 400) serta permintaan tanpa PKCE atau dengan metode PKCE yang salah (galat OAuth).
- **Logout berlapis.** Logout lokal hanya menghapus *cookie* Flask, sedangkan sesi SSO Keycloak tetap aktif sehingga login berikutnya terjadi secara otomatis. *Access token* yang telah diterbitkan tetap berlaku hingga kedaluwarsa (300 s) karena belum diterapkan mekanisme *introspection* atau *revocation*.
- **Risiko yang tersisa.** Keycloak dijalankan dalam mode `start-dev` dengan HTTP (bukan konfigurasi produksi), `SESSION_COOKIE_SECURE=False`, secret disimpan pada `.env`, Keycloak belum menerapkan `cap_drop`, belum dilakukan uji beban maupun uji *brute-force* (fitur `bruteForceProtected` aktif tetapi belum diuji), dan realm hanya berjalan pada satu instans tanpa *backup* maupun *high availability*.

## 7. Kesimpulan
Keycloak, PostgreSQL, dan aplikasi Flask berjalan dengan baik, dan 14 kontrol IAM terpenuhi melalui pengujian dengan klien skrip. Pelaksanaan praktikum memerlukan dua perbaikan kode (penambahan pustaka `requests` dan perubahan sumber pembacaan role) serta satu perpindahan port. Setelah pengujian, *stack* dihentikan dengan `docker compose stop`; container `ghazi-iam-{app,keycloak,db}-1`, volume `ghazi-iam_keycloak-db-data` (berisi realm), dan image `ghazi-iam-flask:1.0` tetap dipertahankan. Untuk demonstrasi, *stack* dapat dijalankan dengan `cd ~/workshop-devops/praktikum-09/iam-lab && docker compose start`. *Stack* Bab 8 dan Bab 9 sama-sama menggunakan port 5000, sehingga keduanya tidak boleh dijalankan bersamaan.
