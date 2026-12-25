# AgriVision NTB — Backend

Layanan FastAPI untuk aplikasi AgriVision NTB. Kunci Azure disimpan di sini, bukan di aplikasi.

## Menjalankan

Butuh Python 3.11 atau lebih baru.

```bash
cd backend
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # lalu isi kunci Azure
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Dokumentasi interaktif ada di `http://localhost:8000/docs`.

Dengan Docker:

```bash
docker build -t agrivision-backend backend
docker run -p 8000:8000 --env-file backend/.env -v agrivision-data:/srv/data agrivision-backend
```

Tanpa kunci Azure, server tetap berjalan: `/severity`, `/reports`, dan `/outbreaks` berfungsi,
sedangkan `/classify` dan `/consult` menjawab `503`.

## Endpoint

| Metode | Alamat | Fungsi |
|--------|--------|--------|
| `GET` | `/health` | Status server dan layanan yang sudah dikonfigurasi |
| `POST` | `/api/v1/severity` | Persentase bagian daun yang bergejala |
| `POST` | `/api/v1/classify` | Klasifikasi penyakit (Azure Custom Vision) |
| `POST` | `/api/v1/consult` | Konsultasi agronomi (Azure OpenAI) |
| `POST` | `/api/v1/reports` | Kirim laporan scan anonim |
| `GET` | `/api/v1/outbreaks?days=30` | Area wabah hasil pengelompokan laporan |

`POST /analyze-severity` dari versi 1 masih ada, tetapi bentuk jawabannya mengikuti
`/api/v1/severity`.

Kode kesalahan: `413` gambar terlalu besar, `422` data tidak valid, `429` terlalu banyak
permintaan, `502` layanan Azure gagal, `503` layanan belum dikonfigurasi.

## Cara kerja

**Keparahan.** Gambar disegmentasi berdasarkan warna HSV. Hijau dihitung sebagai jaringan sehat,
kuning sampai cokelat sebagai jaringan bergejala, dan hanya piksel di dalam garis luar daun yang
dihitung. Hasilnya perkiraan dari warna, bukan diagnosis.

| Bagian bergejala | Tingkat |
|------------------|---------|
| < 1% | `healthy` |
| 1–5% | `low` |
| > 5–20% | `medium` |
| > 20–50% | `high` |
| > 50% | `critical` |

**Wabah.** Laporan dikelompokkan per penyakit, tanaman, dan petak 0,1° (sekitar 11 km). Status
dihitung dari jumlah laporan pada paruh terbaru periode dibandingkan paruh sebelumnya.

## Privasi

Laporan tidak memuat nama, nomor telepon, foto, atau posisi persis. Koordinat dibulatkan ke 0,01°
(sekitar 1 km) sebelum disimpan.

## Batasan

- Pembatas permintaan dihitung per proses dan per alamat IP.
- Laporan tidak diautentikasi, jadi peta wabah adalah informasi awal dari pengguna, bukan data resmi.

## Tes

```bash
pip install -r requirements-dev.txt
pytest
ruff check . && ruff format --check .
```
