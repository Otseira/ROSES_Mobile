import 'dart:io';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

class MockLocationDetector {
  static const _channel = MethodChannel('com.siro/mock_detection');

  static Future<MockLocationResult> detect() async {
    final results = <String, bool>{};
    String? detectionError;

    // Layer 1: Geolocator built-in provider check
    final geo = await _checkGeolocator();
    if (geo.error != null) {
      detectionError ??= geo.error;
    } else {
      results['geolocator'] = geo.isMocked;
    }

    // Layer 2: Native Android deep checks
    if (Platform.isAndroid) {
      for (final entry in {
        'developer_mode': 'isDeveloperOptionsEnabled',
        'mock_apps': 'isMockLocationAppInstalled',
        'mock_enabled': 'isMockLocationEnabled',
        'device_rooted': 'isDeviceRooted',
        'emulator': 'isEmulator',
      }.entries) {
        final native = await _checkNative(entry.value);
        if (native.error != null) {
          detectionError ??= native.error;
        } else {
          results[entry.key] = native.isMocked;
        }
      }
    }

    // Layer 3: Location consistency & teleportation check
    final consistency = await _checkConsistency();
    if (consistency.error != null) {
      detectionError ??= consistency.error;
    } else {
      results['consistency'] = consistency.isMocked;
    }

    final isMocked = results.values.any((v) => v);

    return MockLocationResult(
      isMocked: isMocked,
      details: results,
      riskLevel: detectionError != null && !isMocked
          ? 'ERROR'
          : _riskLevel(results),
      hasError: !isMocked && detectionError != null,
      errorMessage: detectionError,
    );
  }

  static Future<_CheckOutcome> _checkGeolocator() async {
    try {
      final pos = await Geolocator.getCurrentPosition().timeout(
        const Duration(seconds: 10),
      );
      return _CheckOutcome(isMocked: pos.isMocked == true);
    } catch (_) {
      return const _CheckOutcome(
        error: 'Gagal membaca status lokasi GPS perangkat. Pastikan GPS aktif lalu coba lagi.',
      );
    }
  }

  static Future<_CheckOutcome> _checkNative(String method) async {
    try {
      final result = await _channel.invokeMethod<bool>(method);
      if (result == null) {
        return const _CheckOutcome(
          error: 'Gagal memverifikasi integritas sensor lokasi perangkat.',
        );
      }
      return _CheckOutcome(isMocked: result);
    } catch (_) {
      return const _CheckOutcome(
        error: 'Gagal memverifikasi integritas sensor lokasi perangkat.',
      );
    }
  }

  static Future<_CheckOutcome> _checkConsistency() async {
    try {
      final positions = <Position>[];
      for (int i = 0; i < 3; i++) {
        final pos = await Geolocator.getCurrentPosition().timeout(
          const Duration(seconds: 8),
        );
        if (pos.isMocked == true) {
          return const _CheckOutcome(isMocked: true);
        }
        positions.add(pos);
        if (i < 2) {
          await Future.delayed(const Duration(milliseconds: 600));
        }
      }

      for (int i = 1; i < positions.length; i++) {
        final dist = Geolocator.distanceBetween(
          positions[i - 1].latitude,
          positions[i - 1].longitude,
          positions[i].latitude,
          positions[i].longitude,
        );
        // Kecepatan di atas 500m dalam 0.6 detik = lonjakan teleportasi Fake GPS
        if (dist > 500) return const _CheckOutcome(isMocked: true);
      }

      // Akurasi tidak wajar (sinyal sangat kabur atau disimulasikan buruk)
      if (positions.last.accuracy > 100) {
        return const _CheckOutcome(isMocked: true);
      }

      return const _CheckOutcome(isMocked: false);
    } catch (_) {
      return const _CheckOutcome(
        error: 'Timeout memverifikasi kestabilan sinyal GPS. Pindah ke area terbuka lalu coba lagi.',
      );
    }
  }

  static String _riskLevel(Map<String, bool> r) {
    final count = r.values.where((v) => v).length;
    if (count == 0) return 'AMAN';
    if (count <= 1) return 'WASPADA';
    return 'BERBAHAYA';
  }
}

class _CheckOutcome {
  final bool isMocked;
  final String? error;

  const _CheckOutcome({this.isMocked = false, this.error});
}

class MockLocationResult {
  final bool isMocked;
  final Map<String, bool> details;
  final String riskLevel;
  final bool hasError;
  final String? errorMessage;

  MockLocationResult({
    required this.isMocked,
    required this.details,
    required this.riskLevel,
    this.hasError = false,
    this.errorMessage,
  });

  String get userFriendlyMessage {
    if (details['mock_enabled'] == true || details['geolocator'] == true) {
      return 'Fitur Lokasi Tiruan (Mock Location / Fake GPS) terdeteksi aktif pada perangkat Anda. Matikan aplikasi Fake GPS untuk melanjutkan.';
    }
    if (details['mock_apps'] == true) {
      return 'Aplikasi Fake GPS terdeteksi terpasang pada HP Anda. Harap hapus (uninstall) aplikasi Fake GPS untuk melakukan absensi.';
    }
    if (details['device_rooted'] == true) {
      return 'Perangkat terdeteksi mengalami modifikasi sistem (Root). Demi keamanan dan keabsahan absensi, aplikasi tidak diizinkan pada perangkat yang di-root.';
    }
    if (details['emulator'] == true) {
      return 'Aplikasi dijalankan pada Emulator / Komputer. Absensi hanya dapat dilakukan melalui smartphone fisik.';
    }
    if (details['developer_mode'] == true) {
      return 'Opsi Pengembang (Developer Options) aktif pada HP Anda. Nonaktifkan Opsi Pengembang di Pengaturan HP Anda untuk melanjutkan absensi.';
    }
    if (details['consistency'] == true) {
      return 'Terdeteksi anomali pergerakan GPS (lonjakan koordinat tidak wajar). Pastikan Anda berada di luar ruangan dengan sinyal satelit GPS yang stabil.';
    }
    return 'Terdeteksi indikasi manipulasi lokasi palsu pada perangkat.';
  }
}
