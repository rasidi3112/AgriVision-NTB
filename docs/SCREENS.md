# AgriVision NTB - Screens Documentation

## Overview

AgriVision NTB memiliki berbagai layar (screens) yang dirancang untuk memberikan pengalaman pengguna yang profesional dan modern untuk petani di NTB.

---

## Daftar Screens

### 1. Authentication Screens

#### OnboardingScreen
- **Path**: `lib/screens/auth/onboarding_screen.dart`
- **Deskripsi**: Layar pengenalan aplikasi untuk pengguna baru
- **Fitur**:
  - Carousel pengenalan fitur
  - Tombol navigasi ke registrasi

---

### 2. Home & Navigation

#### HomeScreen
- **Path**: `lib/screens/home/home_screen.dart`
- **Deskripsi**: Dashboard utama aplikasi
- **Fitur**:
  - Greeting dinamis berdasarkan waktu
  - Quick stats (total scan, penyakit, jadwal)
  - Akses cepat ke fitur utama
  - Recent scans
  - Upcoming treatments
  - **NEW**: Fitur Lainnya (navigasi ke Encyclopedia, Plant Guide, dll.)

---

### 3. Scan Features

#### ScanScreen
- **Path**: `lib/screens/scan/scan_screen.dart`
- **Deskripsi**: Layar untuk memindai tanaman menggunakan kamera
- **Fitur**:
  - Camera preview
  - Capture & gallery option
  - Flash toggle
  - Tips pengambilan gambar

#### ScanResultScreen
- **Path**: `lib/screens/scan/scan_result_screen.dart`
- **Deskripsi**: Menampilkan hasil analisis penyakit tanaman
- **Fitur**:
  - Detected disease info
  - Confidence score
  - Severity level
  - AI consultation
  - Treatment recommendations

---

### 4. Encyclopedia 

#### EncyclopediaScreen
- **Path**: `lib/screens/encyclopedia/encyclopedia_screen.dart`
- **Deskripsi**: Ensiklopedia lengkap 82 penyakit tanaman
- **Fitur**:
  - Pencarian penyakit
  - Filter berdasarkan tanaman
  - Kartu penyakit
  - Navigasi ke detail penyakit
- **Statistik**: 82 penyakit, 10 jenis tanaman

#### DiseaseDetailScreen
- **Path**: `lib/screens/encyclopedia/disease_detail_screen.dart`
- **Deskripsi**: Detail lengkap penyakit tanaman
- **Fitur**:
  - Nama Indonesia dan Inggris
  - Deskripsi lengkap
  - Gejala visual
  - Penyebab penyakit
  - Tanaman yang terpengaruh
  - Rekomendasi pestisida
  - Tombol konsultasi AI

---

### 5. Plant Guide 

#### PlantGuideScreen
- **Path**: `lib/screens/plant_guide/plant_guide_screen.dart`
- **Deskripsi**: Panduan 10 tanaman utama NTB
- **Fitur**:
  - Tab kategori (Pangan, Hortikultura)
  - Grid view tanaman
  - Kartu tanaman dengan gambar garis
  - Info durasi tanam
  - Navigasi ke detail tanaman

#### PlantDetailScreen
- **Path**: `lib/screens/plant_guide/plant_detail_screen.dart`
- **Deskripsi**: Detail lengkap tanaman
- **Fitur**:
  - Gambar garis tanaman
  - Fase pertumbuhan dengan timeline
  - Info penanaman (jarak, kedalaman, waktu)
  - Kebutuhan nutrisi dengan progress bar
  - Penyakit umum dengan navigasi ke detail
  - Lokasi terbaik di NTB

---

### 6. Pesticide Finder 

#### PesticideFinderScreen
- **Path**: `lib/screens/pesticide/pesticide_finder_screen.dart`
- **Deskripsi**: Pencari obat pertanian/pestisida
- **Fitur**:
  - Pencarian produk
  - Filter berdasarkan tipe (fungisida, insektisida, dll.)
  - Filter kategori (kimia, hayati, organik)
  - Highlight pilihan organik
  - Kartu pestisida dengan harga
  - Navigasi ke detail

#### PesticideDetailScreen
- **Path**: `lib/screens/pesticide/pesticide_detail_screen.dart`
- **Deskripsi**: Detail lengkap pestisida
- **Fitur**:
  - Harga dan packaging
  - Tombol cari toko terdekat
  - Cara penggunaan (dosis, aplikasi, frekuensi)
  - Target penyakit dan hama
  - Peringatan keamanan
  - Alternatif organik

---

### 7. Weather Dashboard 

#### WeatherDashboardScreen
- **Path**: `lib/screens/weather/weather_dashboard_screen.dart`
- **Deskripsi**: Prakiraan BMKG untuk kecamatan yang dipilih
- **Fitur**:
  - Pemilih 117 kecamatan dengan pencarian
  - Cuaca saat ini dan prakiraan 3 hari
  - Kegiatan yang bisa dilakukan dan hari terbaik menyemprot
  - Risiko penyakit dari prakiraan
  - Prakiraan tersimpan, dengan waktu pengambilannya, saat BMKG tidak dapat dihubungi

---

### 8. Prediction & Alerts 

#### PredictionAlertScreen
- **Path**: `lib/screens/prediction/prediction_alert_screen.dart`
- **Deskripsi**: Risiko penyakit dan peringatan untuk kecamatan yang dipilih
- **Fitur**:
  - Risiko dari aturan cuaca, dengan jumlah hari yang mendukung
  - Peringatan cuaca dan laporan wabah dalam radius 25 km
  - Faktor penyebab dan tindakan pencegahan

---

### 9. Farm Management 

#### FarmManagementScreen
- **Path**: `lib/screens/farm/farm_management_screen.dart`
- **Deskripsi**: Daftar lahan, luas, dan fase pertumbuhan

#### FarmActivityScreen
- **Path**: `lib/screens/farm/farm_activity_screen.dart`
- **Deskripsi**: Catatan kegiatan satu lahan, total biaya, dan biaya per hektar

---

### 10. Other Screens

#### ConsultationScreen
- **Path**: `lib/screens/consultation/consultation_screen.dart`
- **Deskripsi**: Tanya jawab agronomi. Tanpa server, jawaban diambil dari ensiklopedia

#### OutbreakMapScreen
- **Path**: `lib/screens/map/outbreak_map_screen.dart`
- **Deskripsi**: Peta laporan komunitas atau temuan dari scan sendiri

#### CalendarScreen
- **Path**: `lib/screens/calendar/calendar_screen.dart`
- **Deskripsi**: Jadwal perawatan, termasuk yang berulang. Geser ke kiri untuk menyelesaikan, ke kanan untuk menghapus

#### HistoryScreen
- **Path**: `lib/screens/history/history_screen.dart`
- **Deskripsi**: Riwayat hasil scan

#### CalculatorScreen
- **Path**: `lib/screens/calculator/calculator_screen.dart`
- **Deskripsi**: Kebutuhan pupuk dan larutan semprot

#### SearchScreen
- **Path**: `lib/screens/search/search_screen.dart`
- **Deskripsi**: Pencarian penyakit, tanaman, dan pestisida

#### ProfileScreen
- **Path**: `lib/screens/profile/profile_screen.dart`
- **Deskripsi**: Profil pengguna dan pengaturan

---

## Sistem Desain

Semua warna ada di `lib/config/app_theme.dart`. Warna yang berbeda di mode terang dan gelap dibaca
lewat `context.colors`.

| Nama | Terang | Kegunaan |
|---|---|---|
| `primaryGreen` | `#1F5B35` | Kepala beranda dan tombol |
| `riceYellow` | `#F4BC3C` | Aksi utama (Scan Daun) dan lencana |
| `colors.amber` | `#8A5300` | Perlu perhatian |
| `colors.red` | `#B3261E` | Bahaya dan jadwal hari ini |
| `colors.surface` | `#FFFFFF` | Kartu, dengan garis `#DBE1D9` |

- **Kartu**: `AppCard`, datar, sudut 12, garis tipis, tanpa bayangan
- **Tanaman**: `CropIcon`, gambar garis untuk 10 tanaman
- **Motif tenun**: `TenunBand`, hanya di beranda dan layar pembuka
- **Huruf**: bawaan HP

---

## Statistik

| Screen Category | Jumlah Screen |
|-----------------|---------------|
| Authentication | 1 |
| Home | 1 |
| Scan | 2 |
| Encyclopedia | 2 |
| Plant Guide | 2 |
| Pesticide | 2 |
| Weather | 1 |
| Prediction | 1 |
| Farm | 2 |
| Other | 7 |
| **Total** | **21** |

---

## Navigasi

### Dari HomeScreen
```
HomeScreen
├── ScanScreen → ScanResultScreen
├── ConsultationScreen
├── OutbreakMapScreen
├── CalendarScreen
├── HistoryScreen
├── EncyclopediaScreen → DiseaseDetailScreen
├── PlantGuideScreen → PlantDetailScreen
├── PesticideFinderScreen → PesticideDetailScreen
├── SearchScreen
├── WeatherDashboardScreen
├── PredictionAlertScreen → DiseaseDetailScreen
├── CalculatorScreen
└── FarmManagementScreen → FarmActivityScreen
```

### Cross-Navigation
- `DiseaseDetailScreen` → `PesticideDetailScreen` (rekomendasi treatment)
- `PredictionAlertScreen` → `DiseaseDetailScreen` (detail penyakit)
- `PlantDetailScreen` → `DiseaseDetailScreen` (penyakit umum)

---

*Diperbarui: Januari 2027*
