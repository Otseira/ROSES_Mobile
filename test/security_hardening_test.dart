import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siro_mobile/core/network/tls_pinning.dart';
import 'package:siro_mobile/core/utils/api_error_mapper.dart';
import 'package:siro_mobile/features/auth/models/user_model.dart';

void main() {
  group('TlsPinning', () {
    test('sha256Hex matches known NIST vector for "abc"', () {
      expect(
        TlsPinning.sha256Hex(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('normalizePin supports formatted hex and base64 sha256 pins', () {
      const expectedHex =
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
      expect(
        TlsPinning.normalizePin(
          'sha256/BA:78:16:BF:8F:01:CF:EA:41:41:40:DE:5D:AE:22:23:B0:03:61:A3:96:17:7A:9C:B4:10:FF:61:F2:00:15:AD',
        ),
        expectedHex,
      );

      final b64 = base64.encode(
        List<int>.generate(
          32,
          (i) => int.parse(expectedHex.substring(i * 2, i * 2 + 2), radix: 16),
        ),
      );
      expect(TlsPinning.normalizePin('sha256/$b64'), expectedHex);
      expect(TlsPinning.normalizePin('invalid-pin'), isNull);
    });

    test('verifyCertDigest accepts pinned digest and rejects others', () {
      final pins = TlsPinning.resolvePins(
        overrideEnvPins:
            'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        TlsPinning.verifyCertDigest(
          'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD',
          pins,
        ),
        isTrue,
      );
      expect(TlsPinning.verifyCertDigest('0' * 64, pins), isFalse);
    });
  });

  group('ApiErrorMapper 401 handling', () {
    test('returns session expired message for 401 on non-login endpoints', () {
      final req = RequestOptions(path: '/me');
      final err = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 401,
          data: {'message': 'Unauthenticated.'},
        ),
        type: DioExceptionType.badResponse,
      );

      expect(
        ApiErrorMapper.mapToMessage(err),
        'Sesi Anda berakhir. Silakan login ulang.',
      );
    });

    test('preserves server message for 401 on /login endpoint', () {
      final req = RequestOptions(path: '/login');
      final err = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 401,
          data: {'message': 'Username/NIK atau password yang Anda masukkan salah.'},
        ),
        type: DioExceptionType.badResponse,
      );

      expect(
        ApiErrorMapper.mapToMessage(err),
        'Username/NIK atau password yang Anda masukkan salah.',
      );
    });
  });

  group('UserModel.canValidasi', () {
    test('matches backend User::canValidasi() roles', () {
      for (final role in [
        'superadmin',
        'hrd',
        'direktur',
        'manajer',
        'manager',
        'kepala_unit',
        'penanggung_jawab',
      ]) {
        final u = UserModel(
          id: 1,
          nik: '100',
          username: 'u',
          nama: 'User',
          role: role,
          managesUnits: [ManagedUnit(id: 1, namaUnit: 'IGD')],
        );
        expect(u.canValidasi, isTrue, reason: 'Expected true for $role');
      }

      final stafWithUnits = UserModel(
        id: 2,
        nik: '101',
        username: 'staf',
        nama: 'Staf',
        role: 'staf',
        managesUnits: [ManagedUnit(id: 1, namaUnit: 'IGD')],
      );
      expect(stafWithUnits.canValidasi, isFalse);
    });
  });
}
