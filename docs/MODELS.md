# 🌾 AgriVision NTB - Model Documentation

## Overview

AgriVision NTB menyimpan datanya dalam model berikut.

---

## 📊 Ringkasan

| Model | Isi | Keterangan |
|-------|-----|------------|
| `Disease` | 82 | Penyakit tanaman |
| `Plant` | 10 | Tanaman utama NTB |
| `Pesticide` | 20 | Pestisida dan agen hayati |
| `AgroShop` | 12 | Toko **contoh**, bukan data nyata |
| `NtbDistrict` | 117 | Kecamatan dengan kode BMKG |
| `ScanResult` | - | Hasil scan dengan status diagnosis |
| `Weather` | - | Prakiraan BMKG |
| `DiseasePrediction` | - | Risiko penyakit dari cuaca |
| `OutbreakData` | - | Area wabah dari laporan |
| `Farm`, `FarmActivity` | - | Lahan, kegiatan, dan biaya |
| `TreatmentSchedule` | - | Jadwal perawatan |
| `User` | - | Profil petani |

### Status diagnosis

| `DiagnosisStatus` | Arti |
|-------------------|------|
| `pending` | Belum didiagnosis: offline atau server tidak menjawab |
| `healthy` | Tidak ada penyakit yang ditemukan |
| `diseased` | Penyakit ditemukan dengan keyakinan sedang atau tinggi |
| `uncertain` | Jawabannya belum cukup jelas |

---

## 🦠 Disease Model (82 Penyakit)

### Kategori Penyakit:
- 🌾 **Padi**: 12 penyakit (blast, tungro, BLB, dll)
- 🌽 **Jagung**: 12 penyakit (bulai, hawar daun, karat, dll)
- 🌶️ **Cabai**: 12 penyakit (antraknosa, layu bakteri, virus, dll)
- 🍅 **Tomat**: 10 penyakit (late blight, fusarium, TYLCV, dll)
- 🧅 **Bawang**: 8 penyakit (purple blotch, antraknosa, dll)
- 🫘 **Kedelai**: 8 penyakit (karat, antraknosa, mosaic, dll)
- 🥜 **Kacang**: 6 penyakit (leaf spot, karat, layu, dll)
- 🍌 **Buah**: 8 penyakit (fusarium, sigatoka, dll)
- 🥒 **Sayuran**: 4 penyakit (downy mildew, black rot, dll)

### Struktur Data:
```dart
Disease(
  id: 'rice_blast',
  name: 'Rice Blast',
  nameIndonesia: 'Blas Padi',
  description: '...',
  symptoms: '...',
  causes: 'Jamur Pyricularia oryzae',
  affectedPlants: ['Padi'],
)
```

### Methods:
- `Disease.getById(id)` - Cari penyakit by ID
- `Disease.getByPlant(plant)` - Filter by tanaman
- `Disease.search(query)` - Pencarian fuzzy
- `Disease.getAllPlants()` - Daftar semua tanaman

---

## 🌱 Plant Model (10 Tanaman NTB)

### Tanaman Tersedia:
1. 🌾 **Padi** (Pare) - 120 hari
2. 🌽 **Jagung** (Batar) - 100 hari
3. 🌶️ **Cabai** (Sebie) - 150 hari
4. 🧅 **Bawang Merah** (Kesuna Barak) - 70 hari
5. 🍅 **Tomat** - 100 hari
6. 🍉 **Semangka** (Semangke) - 75 hari
7. 🫘 **Kedelai** - 85 hari
8. 🥜 **Kacang Tanah** - 100 hari
9. 🫛 **Kacang Hijau** (Kacang Ijo) - 65 hari
10. 🍌 **Pisang** (Biu) - 365 hari

### Fitur:
- **Growth Stages**: Fase pertumbuhan lengkap
- **Planting Info**: Jarak tanam, kebutuhan air, dll
- **Nutrient Requirements**: NPK yang dibutuhkan
- **Common Diseases**: Penyakit yang sering menyerang
- **Best Regions NTB**: Lokasi budidaya terbaik

### Struktur Data:
```dart
Plant(
  id: 'rice',
  name: 'Padi',
  localName: 'Pare',
  growthDurationDays: 120,
  growthStages: [GrowthStage(...)],
  commonDiseases: ['rice_blast', 'rice_tungro'],
  plantingInfo: PlantingInfo(...),
  nutrientRequirement: NutrientRequirement(...),
)
```

---

## 💊 Pesticide Model (20 Produk)

### Kategori:
- 🍄 **Fungisida**: 7 produk (Dithane, Antracol, Score, dll)
- 🐛 **Insektisida**: 5 produk (Regent, Confidor, Decis, dll)
- 🦠 **Bakterisida**: 1 produk (Agrept)
- 🌿 **Organik/Hayati**: 6 produk (Trichoderma, Beauveria, Neem, dll)
- 🌾 **Herbisida**: 2 produk (Gramoxone, Roundup)

### Informasi per Produk:
- Nama dagang & bahan aktif
- Target penyakit/hama
- Dosis & cara aplikasi
- Harga kisaran di toko NTB
- Interval panen
- Peringatan keamanan
- Alternatif organik

### Methods:
- `Pesticide.getById(id)`
- `Pesticide.getByType(type)` - Filter by jenis
- `Pesticide.getByDisease(diseaseId)` - Obat untuk penyakit tertentu
- `Pesticide.getOrganicOptions()` - Pilihan organik

---

## 🌤️ Weather Model

Sumbernya prakiraan BMKG per kecamatan, dibaca oleh `WeatherService`.

- **Cuaca saat ini**: suhu, kelembaban, angin, dan kondisi
- **Prakiraan 3 hari**: suhu terendah dan tertinggi, jam hujan, kondisi terbasah
- **Kategori hujan** (`RainLevel`): `none`, `light`, `moderate`, `heavy`. BMKG tidak memberi jumlah
  milimeter.
- **Rekomendasi**: boleh semprot, panen, tanam, dan pupuk

```dart
final report = await WeatherService().load(NTBRegions.resolve('Lombok Tengah', 'Praya'));
report.current.conditionText;
report.forecast.bestDayForSpraying;
report.forecast.today?.farmingRecommendation.canSpray;
```

---

## 🔮 Prediction Model

`PredictionEngine` mencocokkan prakiraan 3 hari dengan aturan cuaca. Ini bukan model yang dilatih,
dan ambangnya belum diuji di lapangan NTB.

| Penyakit | Hari yang mendukung |
|----------|---------------------|
| Blas padi | Hujan, kelembaban ≥ 85%, suhu 22-29°C |
| Bulai jagung | Hujan, kelembaban ≥ 85%, suhu 22-28°C |
| Antraknosa cabai | Hujan, kelembaban ≥ 80%, suhu 24-31°C |
| Bercak ungu bawang | Hujan, kelembaban ≥ 80%, suhu 21-30°C |
| Keriting kuning cabai, tungro padi | Kering, kelembaban < 80%, suhu ≥ 28°C |

Tingkat risiko dihitung dari jumlah hari yang mendukung:

- **Rendah**: 1 hari
- **Sedang**: lebih dari 1 hari, atau penyakit yang dibawa serangga
- **Tinggi**: semua hari
- **Kritis**: semua hari, dan minimal 2 hari dengan hujan 9 jam atau lebih

---

## 🌾 Farm Model

### Fitur:
- **Multi-Farm Management**: Kelola banyak lahan
- **Activity Tracking**: Catat aktivitas (pupuk, semprot, dll)
- **Growth Stage Tracking**: Fase pertumbuhan
- **Harvest Estimation**: Prediksi panen

### Farm Status:
- 🌱 Preparation - Persiapan lahan
- 🌿 Growing - Masa pertumbuhan
- 🌸 Flowering - Masa pembungaan
- 🌾 Harvesting - Masa panen
- 🏜️ Fallow - Bera/istirahat
- ⚠️ Problem - Ada masalah

### Activity Types:
- 🌱 Planting - Penanaman
- 💚 Fertilizing - Pemupukan
- 💨 Spraying - Penyemprotan
- 💧 Watering - Penyiraman
- 🌿 Weeding - Penyiangan
- 🌾 Harvesting - Panen

---

## 🏪 AgroShop Model (12 Toko Contoh)

### Lokasi Toko:
- **Lombok Tengah**: 2 toko
- **Lombok Timur**: 3 toko (sentra bawang)
- **Lombok Barat**: 2 toko
- **Kota Mataram**: 2 toko (terlengkap)
- **Sumbawa**: 1 toko
- **Bima**: 1 toko
- **Dompu**: 1 toko

### Informasi per Toko:
- Nama, alamat, koordinat GPS
- Produk tersedia
- Jam buka

### Methods:
- `AgroShop.getById(id)`
- `AgroShop.getByRegency(regency)`
- `AgroShop.getNearby(lat, lng, radius)`
- `AgroShop.searchByProduct(product)`

---

## 📱 Usage Example

```dart
// Import semua model
import 'package:agrivision_ntb/models/models.dart';

// Cari penyakit
final blast = Disease.getById('rice_blast');
print(blast?.nameIndonesia); // Blas Padi

// Cari obat untuk penyakit
final treatments = Pesticide.getByDisease('rice_blast');
print(treatments.first.brandName); // Dithane M-45

// Cek info tanaman
final padi = Plant.getById('rice');
print(padi?.growthDurationDays); // 120 hari

// Risiko penyakit dari prakiraan cuaca
final risks = PredictionEngine.predict(report.forecast, plants: ['Padi']);

// Cari toko terdekat
final shops = AgroShop.getNearby(-8.72, 116.27, radiusKm: 10);
```

---

*Diperbarui: Desember 2026*
