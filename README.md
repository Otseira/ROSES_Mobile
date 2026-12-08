# sirom

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# SIROM — Aplikasi Mobile Absensi ROSES

## Build Rilis Resmi (Android)

Pastikan file `android/key.properties` dan keystore rilis tersedia, lalu bangun APK/AAB dengan obfuscation Dart dan TLS certificate pinning produksi:

```bash
flutter build apk --release \
  --obfuscate \
  --split-debug-info=build/symbols \
  --dart-define=TLS_CERT_SHA256_PINS=<PRIMARY_SHA256_HEX>,<BACKUP_SHA256_HEX>
```

Untuk build pengembangan lokal terhadap sertifikat dev (hanya aktif pada `kDebugMode`):

```bash
flutter run --dart-define=ALLOW_DEV_CERTS=true
```

