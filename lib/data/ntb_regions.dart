// AgriVision NTB - Wilayah NTB
// Kabupaten/kota dan kecamatan di Nusa Tenggara Barat.
//
// Kode adm4 adalah kode desa/kelurahan pertama di setiap kecamatan menurut
// daftar resmi Kemendagri (wilayah.id). Setiap kode dan koordinat sudah
// dicocokkan dengan jawaban BMKG pada 25 Desember 2026.

import 'dart:math' as math;

class NtbDistrict {
  final String regency;
  final String name;

  /// Kode wilayah tingkat desa untuk prakiraan cuaca BMKG.
  final String adm4;
  final double latitude;
  final double longitude;

  const NtbDistrict(
    this.regency,
    this.name,
    this.adm4,
    this.latitude,
    this.longitude,
  );
}

class NTBRegions {
  const NTBRegions._();

  static const List<NtbDistrict> all = [
    NtbDistrict('Kota Mataram', 'Ampenan', '52.71.01.1004', -8.5809, 116.0755),
    NtbDistrict(
      'Kota Mataram',
      'Cakranegara',
      '52.71.03.1004',
      -8.5946,
      116.1342,
    ),
    NtbDistrict('Kota Mataram', 'Mataram', '52.71.02.1001', -8.6020, 116.1029),
    NtbDistrict(
      'Kota Mataram',
      'Sandubaya',
      '52.71.06.1001',
      -8.6126,
      116.1290,
    ),
    NtbDistrict(
      'Kota Mataram',
      'Sekarbela',
      '52.71.04.1001',
      -8.6008,
      116.0921,
    ),
    NtbDistrict(
      'Kota Mataram',
      'Selaparang',
      '52.71.05.1001',
      -8.5838,
      116.1048,
    ),
    NtbDistrict(
      'Lombok Barat',
      'Batu Layar',
      '52.01.14.2001',
      -8.5118,
      116.0777,
    ),
    NtbDistrict('Lombok Barat', 'Gerung', '52.01.01.1001', -8.6809, 116.1238),
    NtbDistrict(
      'Lombok Barat',
      'Gunungsari',
      '52.01.09.2001',
      -8.5404,
      116.1024,
    ),
    NtbDistrict('Lombok Barat', 'Kediri', '52.01.02.2001', -8.6360, 116.1579),
    NtbDistrict('Lombok Barat', 'Kuripan', '52.01.15.2001', -8.6737, 116.1615),
    NtbDistrict('Lombok Barat', 'Labuapi', '52.01.08.2001', -8.6193, 116.1466),
    NtbDistrict('Lombok Barat', 'Lembar', '52.01.13.2001', -8.6942, 116.0748),
    NtbDistrict('Lombok Barat', 'Lingsar', '52.01.12.2001', -8.5744, 116.1791),
    NtbDistrict('Lombok Barat', 'Narmada', '52.01.03.2001', -8.5955, 116.1977),
    NtbDistrict('Lombok Barat', 'Sekotong', '52.01.07.2001', -8.7813, 116.0272),
    NtbDistrict(
      'Lombok Tengah',
      'Batukliang',
      '52.02.03.2001',
      -8.6381,
      116.3338,
    ),
    NtbDistrict(
      'Lombok Tengah',
      'Batukliang Utara',
      '52.02.12.2001',
      -8.5227,
      116.3310,
    ),
    NtbDistrict(
      'Lombok Tengah',
      'Janapria',
      '52.02.07.2001',
      -8.7365,
      116.4331,
    ),
    NtbDistrict('Lombok Tengah', 'Jonggat', '52.02.02.2001', -8.6553, 116.2549),
    NtbDistrict('Lombok Tengah', 'Kopang', '52.02.09.2001', -8.6101, 116.3735),
    NtbDistrict('Lombok Tengah', 'Praya', '52.02.01.1001', -8.7020, 116.2771),
    NtbDistrict(
      'Lombok Tengah',
      'Praya Barat',
      '52.02.05.2001',
      -8.7779,
      116.2319,
    ),
    NtbDistrict(
      'Lombok Tengah',
      'Praya Barat Daya',
      '52.02.11.2001',
      -8.7907,
      116.1371,
    ),
    NtbDistrict(
      'Lombok Tengah',
      'Praya Tengah',
      '52.02.10.1001',
      -8.7165,
      116.3117,
    ),
    NtbDistrict(
      'Lombok Tengah',
      'Praya Timur',
      '52.02.06.2001',
      -8.7465,
      116.3509,
    ),
    NtbDistrict(
      'Lombok Tengah',
      'Pringgarata',
      '52.02.08.2001',
      -8.6237,
      116.2475,
    ),
    NtbDistrict('Lombok Tengah', 'Pujut', '52.02.04.2001', -8.8469, 116.2940),
    NtbDistrict('Lombok Timur', 'Aikmel', '52.03.09.2002', -8.5665, 116.5255),
    NtbDistrict('Lombok Timur', 'Jerowaru', '52.03.20.2001', -8.8207, 116.4135),
    NtbDistrict('Lombok Timur', 'Keruak', '52.03.01.2001', -8.7720, 116.5195),
    NtbDistrict(
      'Lombok Timur',
      'Labuhan Haji',
      '52.03.17.1004',
      -8.6628,
      116.5616,
    ),
    NtbDistrict('Lombok Timur', 'Lenek', '52.03.21.2001', -8.5858, 116.5113),
    NtbDistrict('Lombok Timur', 'Masbagik', '52.03.05.2001', -8.6170, 116.4425),
    NtbDistrict(
      'Lombok Timur',
      'Montong Gading',
      '52.03.11.2001',
      -8.5966,
      116.4133,
    ),
    NtbDistrict(
      'Lombok Timur',
      'Pringgabaya',
      '52.03.08.2001',
      -8.5598,
      116.5894,
    ),
    NtbDistrict(
      'Lombok Timur',
      'Pringgasela',
      '52.03.12.2001',
      -8.6093,
      116.4954,
    ),
    NtbDistrict('Lombok Timur', 'Sakra', '52.03.02.2001', -8.6891, 116.4435),
    NtbDistrict(
      'Lombok Timur',
      'Sakra Barat',
      '52.03.19.2001',
      -8.7102,
      116.4415,
    ),
    NtbDistrict(
      'Lombok Timur',
      'Sakra Timur',
      '52.03.18.2001',
      -8.7183,
      116.5021,
    ),
    NtbDistrict('Lombok Timur', 'Sambelia', '52.03.10.2001', -8.2910, 116.5591),
    NtbDistrict('Lombok Timur', 'Selong', '52.03.07.1001', -8.6456, 116.5187),
    NtbDistrict('Lombok Timur', 'Sembalun', '52.03.15.2001', -8.4006, 116.5468),
    NtbDistrict('Lombok Timur', 'Sikur', '52.03.04.2001', -8.6553, 116.4471),
    NtbDistrict(
      'Lombok Timur',
      'Sukamulia',
      '52.03.06.2001',
      -8.6501,
      116.4759,
    ),
    NtbDistrict('Lombok Timur', 'Suralaga', '52.03.13.2001', -8.6057, 116.5079),
    NtbDistrict('Lombok Timur', 'Suwela', '52.03.16.2001', -8.5337, 116.6074),
    NtbDistrict('Lombok Timur', 'Terara', '52.03.03.2001', -8.6339, 116.3836),
    NtbDistrict('Lombok Timur', 'Wanasaba', '52.03.14.2001', -8.5716, 116.5554),
    NtbDistrict('Lombok Utara', 'Bayan', '52.08.04.2001', -8.3262, 116.4183),
    NtbDistrict('Lombok Utara', 'Gangga', '52.08.02.2001', -8.3462, 116.2044),
    NtbDistrict('Lombok Utara', 'Kayangan', '52.08.03.2001', -8.2698, 116.2570),
    NtbDistrict('Lombok Utara', 'Pemenang', '52.08.05.2001', -8.4140, 116.1101),
    NtbDistrict('Lombok Utara', 'Tanjung', '52.08.01.2001', -8.3583, 116.1590),
    NtbDistrict(
      'Sumbawa Barat',
      'Brang Ene',
      '52.07.07.2001',
      -8.7688,
      116.8798,
    ),
    NtbDistrict(
      'Sumbawa Barat',
      'Brang Rea',
      '52.07.05.2001',
      -8.7277,
      116.9180,
    ),
    NtbDistrict('Sumbawa Barat', 'Jereweh', '52.07.01.2001', -8.8376, 116.7996),
    NtbDistrict('Sumbawa Barat', 'Maluk', '52.07.08.2001', -8.9282, 116.7711),
    NtbDistrict(
      'Sumbawa Barat',
      'Poto Tano',
      '52.07.06.2001',
      -8.5745,
      116.8260,
    ),
    NtbDistrict(
      'Sumbawa Barat',
      'Sekongkang',
      '52.07.04.2001',
      -8.9704,
      116.8010,
    ),
    NtbDistrict('Sumbawa Barat', 'Seteluk', '52.07.03.2001', -8.6907, 116.8492),
    NtbDistrict(
      'Sumbawa Barat',
      'Taliwang',
      '52.07.02.1004',
      -8.7636,
      116.8553,
    ),
    NtbDistrict('Sumbawa', 'Alas', '52.04.05.2001', -8.5283, 116.9823),
    NtbDistrict('Sumbawa', 'Alas Barat', '52.04.17.2001', -8.5813, 116.9506),
    NtbDistrict('Sumbawa', 'Batu Lanteh', '52.04.07.2001', -8.6593, 117.1076),
    NtbDistrict('Sumbawa', 'Buer', '52.04.20.2001', -8.4947, 117.0302),
    NtbDistrict('Sumbawa', 'Empang', '52.04.14.2001', -8.8314, 117.9462),
    NtbDistrict('Sumbawa', 'Labangka', '52.04.19.2001', -8.9061, 117.7713),
    NtbDistrict('Sumbawa', 'Labuhan Badas', '52.04.18.2001', -8.4853, 117.3262),
    NtbDistrict('Sumbawa', 'Lantung', '52.04.29.2001', -8.7495, 117.5573),
    NtbDistrict('Sumbawa', 'Lape', '52.04.12.2003', -8.6458, 117.6242),
    NtbDistrict('Sumbawa', 'Lenangguar', '52.04.27.2001', -8.8220, 117.3842),
    NtbDistrict('Sumbawa', 'Lopok', '52.04.26.2001', -8.6746, 117.5290),
    NtbDistrict('Sumbawa', 'Lunyuk', '52.04.02.2001', -8.8851, 117.2465),
    NtbDistrict('Sumbawa', 'Maronge', '52.04.24.2001', -8.7704, 117.6491),
    NtbDistrict('Sumbawa', 'Moyo Hilir', '52.04.09.2001', -8.5400, 117.5050),
    NtbDistrict('Sumbawa', 'Moyo Hulu', '52.04.10.2001', -8.6548, 117.3317),
    NtbDistrict('Sumbawa', 'Moyo Utara', '52.04.23.2001', -8.4399, 117.5255),
    NtbDistrict('Sumbawa', 'Orong Telu', '52.04.28.2001', -8.7815, 117.2281),
    NtbDistrict('Sumbawa', 'Plampang', '52.04.13.2003', -8.7888, 117.7076),
    NtbDistrict('Sumbawa', 'Rhee', '52.04.21.2001', -8.4354, 117.2491),
    NtbDistrict('Sumbawa', 'Ropang', '52.04.11.2002', -8.8059, 117.4483),
    NtbDistrict('Sumbawa', 'Sumbawa', '52.04.08.1001', -8.5182, 117.4346),
    NtbDistrict('Sumbawa', 'Tarano', '52.04.25.2001', -8.7387, 118.0195),
    NtbDistrict('Sumbawa', 'Unter Iwes', '52.04.22.2001', -8.5364, 117.3720),
    NtbDistrict('Sumbawa', 'Utan', '52.04.06.2001', -8.4434, 117.0940),
    NtbDistrict('Dompu', 'Dompu', '52.05.01.1001', -8.5364, 118.4865),
    NtbDistrict('Dompu', 'Hu\'u', '52.05.03.2001', -8.7331, 118.4430),
    NtbDistrict('Dompu', 'Kempo', '52.05.02.2001', -8.5199, 118.2484),
    NtbDistrict('Dompu', 'Kilo', '52.05.04.2001', -8.3468, 118.4365),
    NtbDistrict('Dompu', 'Manggalewa', '52.05.07.2001', -8.4996, 118.3447),
    NtbDistrict('Dompu', 'Pajo', '52.05.08.2001', -8.6070, 118.4795),
    NtbDistrict('Dompu', 'Pekat', '52.05.06.2001', -8.2382, 117.7396),
    NtbDistrict('Dompu', 'Woja', '52.05.05.1001', -8.4813, 118.4261),
    NtbDistrict('Bima', 'Ambalawi', '52.06.10.2001', -8.3379, 118.7633),
    NtbDistrict('Bima', 'Belo', '52.06.04.2001', -8.6466, 118.7617),
    NtbDistrict('Bima', 'Bolo', '52.06.02.2001', -8.4989, 118.5928),
    NtbDistrict('Bima', 'Donggo', '52.06.08.2005', -8.4404, 118.6138),
    NtbDistrict('Bima', 'Lambitu', '52.06.17.2001', -8.5633, 118.7580),
    NtbDistrict('Bima', 'Lambu', '52.06.12.2001', -8.5786, 118.9757),
    NtbDistrict('Bima', 'Langgudu', '52.06.11.2001', -8.6782, 118.7981),
    NtbDistrict('Bima', 'Madapangga', '52.06.13.2001', -8.6344, 118.5400),
    NtbDistrict('Bima', 'Monta', '52.06.01.2005', -8.7753, 118.6354),
    NtbDistrict('Bima', 'Palibelo', '52.06.18.2001', -8.5158, 118.7050),
    NtbDistrict('Bima', 'Parado', '52.06.16.2001', -8.7755, 118.6011),
    NtbDistrict('Bima', 'Sanggar', '52.06.09.2001', -8.3267, 118.1585),
    NtbDistrict('Bima', 'Sape', '52.06.06.2001', -8.5888, 118.8917),
    NtbDistrict('Bima', 'Soromandi', '52.06.15.2001', -8.4493, 118.6546),
    NtbDistrict('Bima', 'Tambora', '52.06.14.2001', -8.1430, 117.7882),
    NtbDistrict('Bima', 'Wawo', '52.06.05.2001', -8.6060, 118.8199),
    NtbDistrict('Bima', 'Wera', '52.06.07.2001', -8.4349, 118.9005),
    NtbDistrict('Bima', 'Woha', '52.06.03.2001', -8.6401, 118.6350),
    NtbDistrict('Kota Bima', 'Asakota', '52.72.03.1001', -8.4459, 118.7232),
    NtbDistrict('Kota Bima', 'Mpunda', '52.72.05.1001', -8.4580, 118.7407),
    NtbDistrict('Kota Bima', 'Raba', '52.72.04.1001', -8.4638, 118.7600),
    NtbDistrict(
      'Kota Bima',
      'Rasanae Barat',
      '52.72.01.1001',
      -8.4766,
      118.7193,
    ),
    NtbDistrict(
      'Kota Bima',
      'Rasanae Timur',
      '52.72.02.1004',
      -8.4845,
      118.7736,
    ),
  ];

  static const NtbDistrict fallback = NtbDistrict(
    'Kota Mataram',
    'Mataram',
    '52.71.02.1001',
    -8.6020,
    116.1029,
  );

  /// Nama lama atau ejaan lain yang mungkin tersimpan di HP pengguna.
  static const Map<String, String> _aliases = {
    'kabupatenbima': 'bima',
    'suela': 'suwela',
    'manggelewa': 'manggalewa',
  };

  static final List<String> regencies = List.unmodifiable({
    for (final district in all) district.regency,
  });

  static List<String> districtsOf(String regency) {
    final key = _key(regency);
    return [
      for (final district in all)
        if (_key(district.regency) == key) district.name,
    ];
  }

  /// Mencari kecamatan tanpa peka huruf besar, spasi, atau ejaan lama.
  static NtbDistrict? find(String regency, String district) {
    final regencyKey = _key(regency);
    final districtKey = _key(district);
    for (final item in all) {
      if (_key(item.regency) == regencyKey && _key(item.name) == districtKey) {
        return item;
      }
    }
    return null;
  }

  static NtbDistrict? byCode(String? adm4) {
    for (final district in all) {
      if (district.adm4 == adm4) return district;
    }
    return null;
  }

  /// Kecamatan untuk profil pengguna. Jika kecamatannya tidak dikenal, pakai
  /// kecamatan pertama di kabupaten itu.
  static NtbDistrict resolve(String regency, String district) {
    final exact = find(regency, district);
    if (exact != null) return exact;
    final key = _key(regency);
    return all.firstWhere(
      (item) => _key(item.regency) == key,
      orElse: () => fallback,
    );
  }

  /// Kecamatan dengan titik acuan terdekat dari sebuah posisi.
  static NtbDistrict nearest(double latitude, double longitude) {
    double distance(NtbDistrict district) {
      final dLat = district.latitude - latitude;
      final dLng =
          (district.longitude - longitude) * math.cos(latitude * math.pi / 180);
      return dLat * dLat + dLng * dLng;
    }

    return all.reduce((a, b) => distance(b) < distance(a) ? b : a);
  }

  static String _key(String name) {
    final key = name.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    return _aliases[key] ?? key;
  }
}
