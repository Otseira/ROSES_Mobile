class AppConstants {
  AppConstants._();

  // API
  static const String baseUrl = 'https://absensi.ropanasuri.com/api';
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // TLS Certificate Pinning (opsional hardcoded pins; dapat disuplai via
  // --dart-define=TLS_CERT_SHA256_PINS=<PRIMARY_HEX>,<BACKUP_HEX>)
  static const List<String> tlsCertSha256Pins = [];

  // Storage Keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';

  // GPS
  static const double maxGpsAccuracy = 80.0; // meter

  // Camera
  static const int maxPhotoSizeKB = 2048; // 2MB
  static const int compressQuality = 80;

  // App Info
  static const String appName = 'ROSES';
  static const String appVersion = '1.0.0';
}
