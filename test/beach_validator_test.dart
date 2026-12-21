import 'package:flutter_test/flutter_test.dart';
import 'package:info_ombak_surfing/logic/beach_validator.dart';

void main() {
  group('validateName', () {
    test('Nama kosong atau null mengembalikan pesan error', () {
      expect(validateName(null), isNotNull);
      expect(validateName(''), isNotNull);
    });

    test('Nama hanya spasi mengembalikan pesan error', () {
      expect(validateName('   '), isNotNull);
    });

    test('Nama lebih dari 50 karakter mengembalikan pesan error', () {
      final String longName = 'A' * 51;
      expect(validateName(longName), isNotNull);
    });

    test('Nama valid (termasuk tepat 50 karakter) mengembalikan null', () {
      expect(validateName('Pantai Uluwatu, Bali'), isNull);
      expect(validateName('A' * 50), isNull);
    });
  });

  group('validateLatitude', () {
    test('Lintang kosong mengembalikan pesan error', () {
      expect(validateLatitude(''), isNotNull);
      expect(validateLatitude('   '), isNotNull);
    });

    test('Lintang bukan angka mengembalikan pesan error', () {
      expect(validateLatitude('abc'), isNotNull);
      expect(validateLatitude('1.2.3'), isNotNull);
    });

    test('Lintang di luar rentang -90..90 mengembalikan pesan error', () {
      expect(validateLatitude('-90.1'), isNotNull);
      expect(validateLatitude('90.1'), isNotNull);
    });

    test('Lintang valid dengan titik atau koma desimal mengembalikan null', () {
      expect(validateLatitude('-8.8149'), isNull);
      expect(validateLatitude('-8,8149'), isNull);
      expect(validateLatitude('-90'), isNull);
      expect(validateLatitude('90'), isNull);
    });
  });

  group('validateLongitude', () {
    test('Bujur kosong mengembalikan pesan error', () {
      expect(validateLongitude(''), isNotNull);
    });

    test('Bujur bukan angka mengembalikan pesan error', () {
      expect(validateLongitude('bukan angka'), isNotNull);
    });

    test('Bujur di luar rentang -180..180 mengembalikan pesan error', () {
      expect(validateLongitude('-180.1'), isNotNull);
      expect(validateLongitude('180.1'), isNotNull);
    });

    test('Bujur valid dengan titik atau koma desimal mengembalikan null', () {
      expect(validateLongitude('115.0884'), isNull);
      expect(validateLongitude('115,0884'), isNull);
      expect(validateLongitude('-180'), isNull);
      expect(validateLongitude('180'), isNull);
    });
  });

  group('parseCoordinate', () {
    test('Mengonversi koma maupun titik desimal menjadi double', () {
      expect(parseCoordinate('-8,8149'), -8.8149);
      expect(parseCoordinate(' 115.0884 '), 115.0884);
      expect(parseCoordinate('abc'), isNull);
    });
  });
}
