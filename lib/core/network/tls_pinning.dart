import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

class TlsPinning {
  TlsPinning._();

  static const String _envPins = String.fromEnvironment('TLS_CERT_SHA256_PINS');
  static const bool _allowDevCerts = bool.fromEnvironment('ALLOW_DEV_CERTS');

  static String sha256Hex(List<int> bytes) {
    return sha256.convert(bytes).toString().toLowerCase();
  }

  static String? normalizePin(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return null;

    if (cleaned.toLowerCase().startsWith('sha256/')) {
      cleaned = cleaned.substring(7);
    } else if (cleaned.toLowerCase().startsWith('sha256:')) {
      cleaned = cleaned.substring(7);
    }

    final hexCandidate = cleaned.replaceAll(RegExp(r'[:\-\s]'), '').toLowerCase();
    if (RegExp(r'^[0-9a-f]{64}$').hasMatch(hexCandidate)) {
      return hexCandidate;
    }

    try {
      final decoded = base64.decode(cleaned);
      if (decoded.length == 32) {
        final sb = StringBuffer();
        for (final b in decoded) {
          sb.write(b.toRadixString(16).padLeft(2, '0'));
        }
        return sb.toString();
      }
    } catch (_) {}

    return null;
  }

  static Set<String> resolvePins({
    String? overrideEnvPins,
    List<String>? basePins,
  }) {
    final result = <String>{};
    final sources = <String>[
      ...(basePins ?? AppConstants.tlsCertSha256Pins),
      ...(overrideEnvPins ?? _envPins).split(','),
    ];

    for (final raw in sources) {
      final normalized = normalizePin(raw);
      if (normalized != null) {
        result.add(normalized);
      }
    }
    return result;
  }

  static bool verifyCertDigest(String certSha256Hex, Set<String> pinnedHexes) {
    if (pinnedHexes.isEmpty) return false;
    return pinnedHexes.contains(certSha256Hex.toLowerCase());
  }

  static void configureDio(
    Dio dio, {
    String? baseUrl,
    List<String>? pins,
  }) {
    final apiHost = Uri.parse(baseUrl ?? AppConstants.baseUrl).host;
    final resolvedPins = resolvePins(basePins: pins);

    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        if (kDebugMode && _allowDevCerts) {
          final client = HttpClient(context: SecurityContext.defaultContext);
          client.badCertificateCallback = (_, host, __) => host == apiHost;
          return client;
        }

        if (resolvedPins.isNotEmpty) {
          // Nonaktifkan system trust roots agar proxy/CA perangkat tidak bisa
          // melewati callback verifikasi pin SHA-256 sertifikat server API.
          final client = HttpClient(
            context: SecurityContext(withTrustedRoots: false),
          );
          client.badCertificateCallback =
              (X509Certificate cert, String host, int port) {
            if (host != apiHost) return false;
            final digest = sha256Hex(cert.der);
            return verifyCertDigest(digest, resolvedPins);
          };
          return client;
        }

        final client = HttpClient(context: SecurityContext.defaultContext);
        client.badCertificateCallback = (_, __, ___) => false;
        return client;
      },
    );
  }
}
