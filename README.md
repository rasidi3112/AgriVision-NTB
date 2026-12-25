> Proyek ini sebelumnya adalah proyek **Microsoft Imagine Cup 2026**, dan sekarang dikembangkan
> secara mandiri sebagai **AgriVision NTB**.

<p align="center">
  <img src="assets/images/app_icon.png" alt="Logo AgriVision NTB" width="110"/>
</p>

<h1 align="center">AgriVision NTB</h1>

<p align="center">
  Deteksi penyakit tanaman, cuaca, dan catatan lahan untuk petani Nusa Tenggara Barat
</p>

<p align="center">
  <a href="https://github.com/rasidi3112/AgriVision-NTB/actions/workflows/ci.yml"><img src="https://github.com/rasidi3112/AgriVision-NTB/actions/workflows/ci.yml/badge.svg" alt="CI"/></a>
  <img src="https://img.shields.io/badge/Flutter-3.32-02569B?logo=flutter" alt="Flutter 3.32"/>
  <img src="https://img.shields.io/badge/FastAPI-Python%203.11+-009688?logo=fastapi" alt="FastAPI"/>
  <img src="https://img.shields.io/badge/license-MIT-green" alt="Lisensi MIT"/>
</p>

<p align="center">
  <img src="screenshots/home_screen.png" width="250" alt="Beranda"/>
  <img src="screenshots/weather_screen.png" width="250" alt="Cuaca BMKG"/>
  <img src="screenshots/outbreak_map.png" width="250" alt="Peta sebaran penyakit"/>
  <br/>
  <img src="screenshots/calendar_screen.png" width="250" alt="Jadwal perawatan"/>
  <img src="screenshots/history_screen.png" width="250" alt="Riwayat scan"/>
  <img src="screenshots/profile_screen.png" width="250" alt="Profil"/>
  <br/>
  <em>Tampilan versi 2.0. Scan dan jadwal di gambar adalah data contoh.</em>
</p>

## Fitur

- **Scan daun:** dugaan penyakit, dan keparahan yang diukur dari foto
- **Konsultasi AI**, dengan jawaban dari ensiklopedia saat offline
- **Cuaca BMKG** untuk 117 kecamatan, risiko penyakit, dan hari terbaik menyemprot
- **Peta sebaran penyakit** dari laporan anonim
- **Jadwal perawatan, catatan lahan dan biaya,** serta kalkulator pupuk dan semprot
- **Ensiklopedia** 82 penyakit, 10 tanaman, dan 20 pestisida
- Bahasa Indonesia, Inggris, Sasak, Samawa, dan Mbojo

## Menjalankan

**Backend** (Python 3.11+)

```bash
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env    # isi kunci Azure
uvicorn main:app --host 0.0.0.0 --port 8000
```

**Aplikasi** (Flutter 3.32), dari folder utama

```bash
cp config/example.json config/dev.json    # isi alamat backend
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

Tanpa backend, aplikasi tetap berjalan, tetapi scan menunggu diagnosis.

## Catatan

- Hasil scan adalah perkiraan awal. Pastikan dengan penyuluh pertanian sebelum menyemprot.
- Foto dikirim hanya untuk diagnosis. Laporan ke peta mati secara bawaan dan tidak memuat nama.
- Model Azure Custom Vision tidak disertakan, dan daftar toko masih contoh.

Selengkapnya: [Backend](backend/README.md) · [Model data](docs/MODELS.md) ·
[Layar](docs/SCREENS.md) · [Perubahan](CHANGELOG.md)

Data cuaca dari **BMKG**, peta © kontributor OpenStreetMap. Lisensi [MIT](LICENSE).
