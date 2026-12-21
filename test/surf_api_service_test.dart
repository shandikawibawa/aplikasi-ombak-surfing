import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:info_ombak_surfing/logic/surf_evaluator.dart';
import 'package:info_ombak_surfing/models/beach.dart';
import 'package:info_ombak_surfing/models/hourly_forecast.dart';
import 'package:info_ombak_surfing/services/surf_api_service.dart';

void main() {
  const Beach testBeach = Beach(
    id: 'test',
    name: 'Pantai Test',
    latitude: -8.8149,
    longitude: 115.0884,
  );

  test('Menggabungkan data ombak dan angin berdasarkan jam yang sama', () async {
    final MockClient mockClient = MockClient((http.Request request) async {
      if (request.url.host == 'marine-api.open-meteo.com') {
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': [
                '2026-12-03T06:00',
                '2026-12-03T07:00',
                '2026-12-03T08:00',
              ],
              'wave_height': [1.5, 0.8, 3.5],
            },
          }),
          200,
        );
      }
      if (request.url.host == 'api.open-meteo.com') {
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': [
                '2026-12-03T06:00',
                '2026-12-03T07:00',
                '2026-12-03T08:00',
              ],
              'wind_speed_10m': [10.0, 20.0, 5.0],
            },
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final SurfApiService service = SurfApiService(client: mockClient);
    final List<HourlyForecast> result = await service.fetchForecast(testBeach);

    expect(result.length, 3);
    expect(result[0].time, DateTime(2026, 12, 3, 6, 0));
    expect(result[0].waveHeightMeters, 1.5);
    expect(result[0].windSpeedKmh, 10.0);
    expect(result[0].condition, SurfCondition.bagus);

    expect(result[1].condition, SurfCondition.sedang);
    expect(result[2].condition, SurfCondition.buruk);
  });

  test('Melempar SurfApiException dengan pesan jelas saat tidak ada internet',
      () async {
    final MockClient mockClient = MockClient((_) async {
      throw const SocketException('No internet');
    });

    final SurfApiService service = SurfApiService(client: mockClient);

    expect(
      () => service.fetchForecast(testBeach),
      throwsA(
        isA<SurfApiException>().having(
          (e) => e.message,
          'message',
          contains('internet'),
        ),
      ),
    );
  });

  test('Melakukan percobaan ulang otomatis saat server mengembalikan kode 429',
      () async {
    int marineAttempts = 0;

    final MockClient mockClient = MockClient((http.Request request) async {
      if (request.url.host == 'marine-api.open-meteo.com') {
        marineAttempts++;
        if (marineAttempts == 1) {
          return http.Response(
            '{"reason":"Too many concurrent requests","error":true}',
            429,
          );
        }
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': ['2026-12-03T06:00'],
              'wave_height': [1.5],
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'hourly': {
            'time': ['2026-12-03T06:00'],
            'wind_speed_10m': [10.0],
          },
        }),
        200,
      );
    });

    final SurfApiService service = SurfApiService(client: mockClient);
    final List<HourlyForecast> result = await service.fetchForecast(testBeach);

    expect(marineAttempts, 2);
    expect(result.length, 1);
    expect(result.first.condition, SurfCondition.bagus);
  });
}
