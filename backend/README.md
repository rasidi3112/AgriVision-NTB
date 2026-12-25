# AgriVision NTB — Backend

Server bersama untuk aplikasi AgriVision NTB, opsional. Dengan server ini pengguna tidak perlu
mengisi API key Groq sendiri, dan peta wabah komunitas aktif. Kunci Groq disimpan di sini.

Hubungkan aplikasi ke server saat membuatnya:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://alamat-server-anda
```

Emulator Android memakai `http://10.0.2.2:8000`, dan HP fisik memakai alamat IP komputer. Bila
pengguna juga mengisi kunci Groq di Profil, kunci itu yang dipakai.

## Menjalankan

Butuh Python 3.11 atau lebih baru.

```bash
cd backend
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # lalu isi GROQ_API_KEY
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Dokumentasi interaktif ada di `http://localhost:8000/docs`.

Dengan Docker:

```bash
docker build -t agrivision-backend backend
docker run -p 8000:8000 --env-file backend/.env -v agrivision-data:/srv/data agrivision-backend
```

Tanpa kunci Groq, server tetap berjalan: `/severity`, `/reports`, dan `/outbreaks` berfungsi,
sedangkan `/classify` dan `/consult` menjawab `503`.

## Endpoint

| Metode | Alamat | Fungsi |
|--------|--------|--------|
| `GET` | `/health` | Status server dan layanan yang sudah dikonfigurasi |
| `POST` | `/api/v1/severity` | Persentase bagian daun yang bergejala |
| `POST` | `/api/v1/classify` | Dugaan penyakit dari foto (`file`) dan nama tanaman (`plant`) |
| `POST` | `/api/v1/consult` | Konsultasi agronomi |
| `POST` | `/api/v1/reports` | Kirim laporan scan anonim |
| `GET` | `/api/v1/outbreaks?days=30` | Area wabah hasil pengelompokan laporan |

`POST /analyze-severity` dari versi 1 masih ada, tetapi bentuk jawabannya mengikuti
`/api/v1/severity`.

Kode kesalahan: `413` gambar terlalu besar, `422` data tidak valid, `429` terlalu banyak
permintaan, `502` Groq gagal, `503` layanan belum dikonfigurasi.

## Groq

| Variabel | Bawaan | Fungsi |
|----------|--------|--------|
| `GROQ_API_KEY` | - | Dari [console.groq.com/keys](https://console.groq.com/keys) |
| `GROQ_VISION_MODEL` | `qwen/qwen3.8-27b` | Membaca foto daun |
| `GROQ_CHAT_MODEL` | `openai/gpt-oss-120b` | Konsultasi |

Groq menandai model fotonya sebagai *preview*, jadi model itu bisa diganti sewaktu-waktu. Bila
diagnosis tiba-tiba gagal, periksa [daftar model](https://console.groq.com/docs/models) dan ubah
variabelnya tanpa mengubah kode.

## Memasang di Render

Berkas `render.yaml` sudah disiapkan. Pada paket gratis, server tidur setelah 15 menit tanpa
pengunjung, butuh sekitar satu menit untuk bangun, dan **laporan wabah hilang** setiap kali tidur.
Untuk menyimpannya, pakai paket berbayar dengan disk dan arahkan `DATABASE_PATH` ke disk itu.

## Cara kerja

**Diagnosis.** Model hanya boleh memilih penyakit tanaman itu dari ensiklopedia aplikasi, "sehat",
atau "tidak tahu". Keyakinannya berupa kata (rendah, sedang, tinggi) yang dipetakan ke 0,4, 0,7, dan
0,9. Angka itu urutan, bukan akurasi yang terukur. Foto diperkecil dan metadatanya dibuang sebelum
dikirim.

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
