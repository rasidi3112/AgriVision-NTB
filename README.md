> **Catatan proyek:** AgriVision NTB sebelumnya adalah proyek **Microsoft Imagine Cup 2026**
> (repositori `IMAGINE-CUP-MICROSOFT-2026`). Sekarang proyek ini dikembangkan secara mandiri dengan
> nama **AgriVision NTB**.
>
> **Project note:** AgriVision NTB started as a **Microsoft Imagine Cup 2026** entry. It is now
> developed independently under its own name.

<p align="center">
  <img src="assets/images/app_icon.png" alt="Logo AgriVision NTB" width="120"/>
</p>

<h1 align="center">AgriVision NTB</h1>

<p align="center">
  <strong>Deteksi penyakit tanaman, cuaca, dan catatan lahan untuk petani Nusa Tenggara Barat</strong>
</p>

<p align="center">
  <a href="https://github.com/rasidi3112/AgriVision-NTB/actions/workflows/ci.yml"><img src="https://github.com/rasidi3112/AgriVision-NTB/actions/workflows/ci.yml/badge.svg" alt="CI"/></a>
  <img src="https://img.shields.io/badge/version-2.0.0-2E7D32" alt="Versi 2.0.0"/>
  <img src="https://img.shields.io/badge/Flutter-3.32-02569B?logo=flutter" alt="Flutter 3.32"/>
  <img src="https://img.shields.io/badge/FastAPI-Python%203.11+-009688?logo=fastapi" alt="FastAPI"/>
  <img src="https://img.shields.io/badge/license-MIT-green" alt="Lisensi MIT"/>
</p>

<p align="center">
  <a href="#fitur">Fitur</a> •
  <a href="#mulai-cepat">Mulai Cepat</a> •
  <a href="#cara-kerja">Cara Kerja</a> •
  <a href="#privasi">Privasi</a> •
  <a href="#batasan">Batasan</a> •
  <a href="CHANGELOG.md">Perubahan</a>
</p>

---

## Fitur

| Fitur | Keterangan | Offline |
|-------|------------|:-------:|
| **Scan daun** | Klasifikasi penyakit lewat server, keparahan diukur langsung di HP | Sebagian |
| **Konsultasi** | Tanya jawab agronomi; tanpa server, jawaban diambil dari ensiklopedia | Sebagian |
| **Cuaca BMKG** | Prakiraan 3 hari untuk 117 kecamatan di NTB, plus hari terbaik menyemprot | Simpanan terakhir |
| **Risiko penyakit** | Aturan cuaca untuk 6 penyakit padi, jagung, cabai, dan bawang | Simpanan terakhir |
| **Peta wabah** | Laporan anonim dari pengguna, atau temuan dari scan sendiri | Scan sendiri |
| **Jadwal perawatan** | Pengingat, jadwal berulang, dan jadwal yang terlewat | Ya |
| **Lahan** | Data lahan, catatan kegiatan, dan biaya per hektar | Ya |
| **Kalkulator** | Kebutuhan pupuk dan larutan semprot per tangki | Ya |
| **Pencarian** | 82 penyakit, 10 tanaman, dan pestisida sekaligus | Ya |
| **Laporan PDF dan suara** | Hasil scan dapat dibagikan atau dibacakan | Ya |

Bahasa: Indonesia, Inggris, Sasak, Samawa, dan Mbojo. Teks baru di versi 2 tersedia dalam bahasa
Indonesia dan Inggris; bahasa daerah memakai teks Indonesia sampai diterjemahkan penuturnya.

### Tangkapan layar

<p align="center">
  <img src="screenshots/home_screen.png" width="180" alt="Beranda"/>
  <img src="screenshots/outbreak_map.png" width="180" alt="Peta wabah"/>
  <img src="screenshots/calendar_screen.png" width="180" alt="Jadwal"/>
  <img src="screenshots/history_screen.png" width="180" alt="Riwayat"/>
  <img src="screenshots/profile_screen.png" width="180" alt="Profil"/>
</p>
<p align="center"><em>Gambar dari versi 1.0. Angka di dalamnya adalah data contoh.</em></p>

---

## Mulai Cepat

Butuh Flutter 3.32 dan Python 3.11 atau lebih baru.

**1. Jalankan backend**

```bash
git clone https://github.com/rasidi3112/AgriVision-NTB.git
cd AgriVision-NTB/backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env    # isi kunci Azure
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**2. Jalankan aplikasi** dari folder utama, di terminal lain

```bash
cp config/example.json config/dev.json    # isi alamat backend
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

| Perangkat | `API_BASE_URL` |
|-----------|----------------|
| Emulator Android | `http://10.0.2.2:8000` |
| Simulator iOS | `http://localhost:8000` |
| HP fisik | `http://<alamat IP komputer>:8000` |

Tanpa `API_BASE_URL`, aplikasi tetap berjalan. Cuaca, jadwal, lahan, kalkulator, dan ensiklopedia
berfungsi, sedangkan scan menunggu diagnosis.

> **Pindah dari versi 1:** kunci Azure tidak lagi dibaca dari `.env` di folder utama. Pindahkan ke
> `backend/.env`. Kunci yang pernah dibangun ke dalam APK sebaiknya diganti, karena isi APK dapat
> dibaca siapa saja.

---

## Cara Kerja

```mermaid
flowchart LR
    subgraph HP[Aplikasi Flutter]
        A[Foto daun] --> B[Ukur keparahan]
        B --> C[(SQLite)]
        E[Ensiklopedia]
    end
    subgraph Server[Backend FastAPI]
        F[classify] 
        G[consult]
        H[reports / outbreaks]
        I[(Laporan anonim)]
    end
    B -->|foto| F --> J[Azure Custom Vision]
    E -.->|cadangan offline| K[Konsultasi]
    K --> G --> L[Azure OpenAI]
    C -->|bila diizinkan| H --> I
    M[BMKG] --> N[Cuaca dan risiko]
```

- **Diagnosis dan keparahan dipisah.** Keyakinan model menyatakan seberapa yakin model pada nama
  penyakitnya. Keparahan adalah bagian daun yang menguning atau mencokelat, dihitung dari foto.
- **Tidak ada jawaban bukan berarti sehat.** Scan yang gagal berstatus *Menunggu* dan didiagnosis
  ulang saat online. Hasil dengan keyakinan di bawah 60% berstatus *Belum pasti*.
- **Risiko penyakit memakai aturan**, bukan model yang dilatih. Lihat
  [prediction.dart](lib/models/prediction.dart).

### Struktur

```
lib/
├── config/       Pengaturan dan tema
├── data/         117 kecamatan dengan kode BMKG
├── models/       Data penyakit, tanaman, pestisida, lahan, cuaca
├── providers/    AppProvider (data petani), FieldProvider (cuaca dan wabah)
├── services/     Diagnosis, cuaca, sinkronisasi, penyimpanan, PDF
├── screens/      Layar
└── widgets/      Komponen bersama
backend/          API FastAPI, tes, dan Dockerfile
docs/             Dokumentasi model dan layar
test/             Tes aplikasi
```

---

## Privasi

- Data petani, foto, dan catatan disimpan di HP.
- Foto dikirim ke backend dan Azure hanya untuk didiagnosis. Backend tidak menyimpannya.
- Laporan untuk peta wabah **mati secara bawaan**. Bila dinyalakan di Profil, yang dikirim hanya
  penyakit, tanaman, keparahan, waktu, dan posisi yang dibulatkan sekitar 1 km.

## Batasan

- Hasil scan adalah perkiraan awal. Pastikan dengan penyuluh pertanian (PPL) sebelum menyemprot.
- Akurasi klasifikasi bergantung pada model Azure Custom Vision yang Anda latih. Model tidak
  disertakan di repositori ini.
- Pengukuran keparahan memakai warna, jadi daun yang memang berwarna kuning atau ungu dapat salah
  terbaca.
- Ambang aturan risiko penyakit belum diuji di lapangan NTB.
- BMKG hanya memberi kategori hujan, bukan jumlah milimeter.
- Daftar toko pertanian masih contoh.

## Pengembangan

```bash
flutter analyze && flutter test
cd backend && pip install -r requirements-dev.txt && pytest
```

Kontribusi diterima lewat pull request, terutama terjemahan Sasak, Samawa, dan Mbojo dari penutur
asli, serta data toko pertanian yang sudah diverifikasi.

| Dokumen | Isi |
|---------|-----|
| [Backend](backend/README.md) | Endpoint, konfigurasi, dan Docker |
| [Model data](docs/MODELS.md) | Struktur data aplikasi |
| [Layar](docs/SCREENS.md) | Daftar layar |
| [Perubahan](CHANGELOG.md) | Riwayat versi |

Data cuaca: **BMKG** (Badan Meteorologi, Klimatologi, dan Geofisika). Peta: © kontributor
OpenStreetMap.

## Lisensi

[MIT](LICENSE) — Tim AgriVision NTB
