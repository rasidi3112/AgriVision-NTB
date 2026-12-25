// AgriVision NTB - Application Configuration

class AppConfig {
  /// Address of the AgriVision backend. Set it at build time:
  /// `flutter run --dart-define-from-file=config/dev.json`
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  // App Settings
  static const String appName = 'AgriVision NTB';
  static const String appVersion = '2.1.1';
  static const String appTagline = 'Petani Cerdas, Pertanian Sehat';

  // NTB Region Bounds (Nusa Tenggara Barat)
  static const double ntbMinLat = -9.2;
  static const double ntbMaxLat = -8.0;
  static const double ntbMinLng = 115.7;
  static const double ntbMaxLng = 119.4;

  // Default Location (Mataram, NTB)
  static const double defaultLat = -8.5833;
  static const double defaultLng = 116.1167;
}
