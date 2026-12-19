import 'package:flutter_test/flutter_test.dart';
import 'package:info_ombak_surfing/logic/surf_evaluator.dart';
import 'package:info_ombak_surfing/models/hourly_forecast.dart';

void main() {
  group('evaluateSurfCondition - contoh uji wajib', () {
    test('Ombak 1,5 m, angin 10 km/jam -> Bagus', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 1.5, windSpeedKmh: 10),
        SurfCondition.bagus,
      );
    });

    test('Ombak 0,8 m, angin 20 km/jam -> Sedang', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 0.8, windSpeedKmh: 20),
        SurfCondition.sedang,
      );
    });

    test('Ombak 3,5 m, angin 5 km/jam -> Buruk', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 3.5, windSpeedKmh: 5),
        SurfCondition.buruk,
      );
    });
  });

  group('evaluateSurfCondition - batas rentang', () {
    test('Batas bawah & atas ombak Bagus bersifat inklusif (1,0 dan 2,5 m)', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 1.0, windSpeedKmh: 14.9),
        SurfCondition.bagus,
      );
      expect(
        evaluateSurfCondition(waveHeightMeters: 2.5, windSpeedKmh: 0.0),
        SurfCondition.bagus,
      );
    });

    test('Angin tepat 15 km/jam bukan Bagus melainkan Sedang', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 1.5, windSpeedKmh: 15.0),
        SurfCondition.sedang,
      );
    });

    test('Batas bawah & atas ombak Sedang bersifat inklusif (0,5 dan 3,0 m)', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 0.5, windSpeedKmh: 24.9),
        SurfCondition.sedang,
      );
      expect(
        evaluateSurfCondition(waveHeightMeters: 3.0, windSpeedKmh: 10.0),
        SurfCondition.sedang,
      );
    });

    test('Angin tepat 25 km/jam menjadi Buruk', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 1.5, windSpeedKmh: 25.0),
        SurfCondition.buruk,
      );
    });

    test('Ombak di bawah 0,5 m atau di atas 3,0 m menjadi Buruk', () {
      expect(
        evaluateSurfCondition(waveHeightMeters: 0.4, windSpeedKmh: 5.0),
        SurfCondition.buruk,
      );
      expect(
        evaluateSurfCondition(waveHeightMeters: 3.1, windSpeedKmh: 5.0),
        SurfCondition.buruk,
      );
    });
  });

  group('findBestHourToday', () {
    final DateTime today = DateTime(2026, 12, 3);

    test('Memilih jam dengan kondisi terbaik (Bagus > Sedang > Buruk)', () {
      final List<HourlyForecast> forecasts = [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 6, 0),
          waveHeightMeters: 3.5,
          windSpeedKmh: 5, // Buruk
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 9, 0),
          waveHeightMeters: 0.8,
          windSpeedKmh: 20, // Sedang
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 14, 0),
          waveHeightMeters: 1.5,
          windSpeedKmh: 10, // Bagus
        ),
      ];

      final HourlyForecast? best =
          findBestHourToday(forecasts, referenceDate: today);

      expect(best, isNotNull);
      expect(best!.time, DateTime(2026, 12, 3, 14, 0));
      expect(best.condition, SurfCondition.bagus);
    });

    test('Jika kondisi sama, memilih jam yang paling pagi', () {
      final List<HourlyForecast> forecasts = [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 15, 0),
          waveHeightMeters: 1.6,
          windSpeedKmh: 8, // Bagus
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 7, 0),
          waveHeightMeters: 1.2,
          windSpeedKmh: 12, // Bagus (paling pagi)
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 11, 0),
          waveHeightMeters: 2.0,
          windSpeedKmh: 5, // Bagus
        ),
      ];

      final HourlyForecast? best =
          findBestHourToday(forecasts, referenceDate: today);

      expect(best, isNotNull);
      expect(best!.time, DateTime(2026, 12, 3, 7, 0));
    });

    test('Mengabaikan prakiraan hari besok', () {
      final List<HourlyForecast> forecasts = [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 3, 10, 0),
          waveHeightMeters: 0.8,
          windSpeedKmh: 20, // Sedang (hari ini)
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 4, 6, 0),
          waveHeightMeters: 1.5,
          windSpeedKmh: 5, // Bagus (besok)
        ),
      ];

      final HourlyForecast? best =
          findBestHourToday(forecasts, referenceDate: today);

      expect(best, isNotNull);
      expect(best!.time, DateTime(2026, 12, 3, 10, 0));
      expect(best.condition, SurfCondition.sedang);
    });

    test('Mengembalikan null jika tidak ada data untuk hari ini', () {
      final List<HourlyForecast> forecasts = [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 4, 8, 0),
          waveHeightMeters: 1.5,
          windSpeedKmh: 10,
        ),
      ];

      final HourlyForecast? best =
          findBestHourToday(forecasts, referenceDate: today);

      expect(best, isNull);
    });
  });

  group('findCurrentHourForecast', () {
    test('Mengembalikan prakiraan untuk jam yang sedang berlangsung', () {
      final List<HourlyForecast> forecasts = [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 19, 10, 0),
          waveHeightMeters: 0.8,
          windSpeedKmh: 20,
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 19, 11, 0),
          waveHeightMeters: 1.5,
          windSpeedKmh: 10,
        ),
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 19, 12, 0),
          waveHeightMeters: 3.5,
          windSpeedKmh: 5,
        ),
      ];

      final HourlyForecast? current = findCurrentHourForecast(
        forecasts,
        referenceTime: DateTime(2026, 12, 19, 11, 45),
      );

      expect(current, isNotNull);
      expect(current!.time, DateTime(2026, 12, 19, 11, 0));
      expect(current.condition, SurfCondition.bagus);
    });

    test('Mengembalikan null jika jam saat ini tidak ditemukan', () {
      final List<HourlyForecast> forecasts = [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 19, 10, 0),
          waveHeightMeters: 1.5,
          windSpeedKmh: 10,
        ),
      ];

      final HourlyForecast? current = findCurrentHourForecast(
        forecasts,
        referenceTime: DateTime(2026, 12, 19, 15, 0),
      );

      expect(current, isNull);
    });
  });
}
