# Nomor 4 — Least Privilege Akun Ingest

## Pertanyaan

**Demonstrasi:** Tunjukkan `\dp logs.fluentbit` dan `\dn+ logs` di psql. Jelaskan hak apa saja yang dimiliki akun Fluent Bit dan mengapa.

**Pertanyaan lanjutan:** Apa beda dampaknya bila kredensial `fluentbit_user` bocor dibanding kredensial admin?

## Jawaban

### Demonstrasi

| Objek | Hak `fluentbit_user` | Arti |
|---|---|---|
| Tabel `logs.fluentbit` | `fluentbit_user=ar/ghazi_admin` | `a` INSERT, `r` SELECT; tanpa UPDATE, DELETE, TRUNCATE |
| Schema `logs` | `fluentbit_user=UC/ghazi_admin` | `U` USAGE untuk memakai schema, `C` CREATE agar plugin dapat membuat tabel bila belum ada |
| Atribut role | `rolsuper f`, `rolcreaterole f`, `rolcreatedb f` | Bukan superuser |

Uji negatif (dibungkus `BEGIN ... ROLLBACK`):

- `DELETE FROM logs.fluentbit` → `ERROR: permission denied for table fluentbit`
- `DROP TABLE logs.fluentbit` → `ERROR: must be owner of table fluentbit`

Akun ingest hanya perlu menambah record, sehingga hak dibatasi pada INSERT dan SELECT. Hak `CREATE` pada schema lebih longgar dari kebutuhan setelah tabel ada dan sebaiknya dicabut setelah schema stabil.

### Pertanyaan lanjutan

| Dampak | `fluentbit_user` bocor | Admin (`ghazi_admin`) bocor |
|---|---|---|
| Membaca log | Ya | Ya |
| Menyisipkan log palsu | Ya | Ya |
| Mengubah atau menghapus log | Tidak | Ya |
| `DROP`, mengubah role dan hak | Tidak | Ya (`rolsuper t`) |
| Eksekusi di sisi server (`COPY ... PROGRAM`) | Tidak | Mungkin, karena superuser |

Kebocoran akun ingest merusak kerahasiaan log dan integritas penambahan data. Kebocoran admin dapat menghapus seluruh bukti dan membuka akses ke server database.

## Screenshot (Bukti)

![Hak tabel, schema, atribut role, dan uji DELETE/DROP](images/nomor-04.png)
