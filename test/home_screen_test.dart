import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:info_ombak_surfing/models/beach.dart';
import 'package:info_ombak_surfing/models/hourly_forecast.dart';
import 'package:info_ombak_surfing/screens/home_screen.dart';
import 'package:info_ombak_surfing/services/local_storage_service.dart';
import 'package:info_ombak_surfing/services/surf_api_service.dart';
import 'package:info_ombak_surfing/services/surf_repository.dart';

class _FakeSurfRepository extends SurfRepository {
  _FakeSurfRepository(this._handlers);

  final Map<String, Future<BeachForecastResult> Function()> _handlers;

  @override
  Future<BeachForecastResult> getForecast(Beach beach) {
    final Future<BeachForecastResult> Function()? handler = _handlers[beach.id];
    if (handler == null) {
      return Future.error(const SurfApiException('Tidak ada internet.'));
    }
    return handler();
  }
}

class _FailingApiService extends SurfApiService {
  @override
  Future<List<HourlyForecast>> fetchForecast(Beach beach) {
    throw const SurfApiException('Tidak ada koneksi internet.');
  }
}

class _InMemoryStorageService extends LocalStorageService {
  _InMemoryStorageService(this._cache);

  final Map<String, CachedBeachForecast> _cache;

  @override
  Future<CachedBeachForecast?> loadForecast(String beachId) async {
    return _cache[beachId];
  }
}

void main() {
  const Beach beachA = Beach(
    id: 'a',
    name: 'Pantai A',
    latitude: -8.8149,
    longitude: 115.0884,
  );
  const Beach beachB = Beach(
    id: 'b',
    name: 'Pantai B',
    latitude: -8.7185,
    longitude: 115.1686,
  );

  final DateTime fixedNow = DateTime(2026, 12, 19, 11, 30);

  testWidgets(
      'Menampilkan indikator loading kecil saat belum selesai, lalu badge kondisi, ombak, dan angin saat selesai',
      (WidgetTester tester) async {
    final Completer<BeachForecastResult> completerB =
        Completer<BeachForecastResult>();

    final _FakeSurfRepository repo = _FakeSurfRepository({
      'a': () async => BeachForecastResult(
            forecasts: [
              HourlyForecast.fromValues(
                time: DateTime(2026, 12, 19, 11, 0),
                waveHeightMeters: 1.5,
                windSpeedKmh: 10.0,
              ),
            ],
            lastUpdated: fixedNow,
            isFromCache: false,
          ),
      'b': () => completerB.future,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          repository: repo,
          beaches: const [beachA, beachB],
          nowProvider: () => fixedNow,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Bagus'), findsOneWidget);
    expect(find.text('Ombak 1.5 m  •  Angin 10.0 km/jam'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completerB.complete(
      BeachForecastResult(
        forecasts: [
          HourlyForecast.fromValues(
            time: DateTime(2026, 12, 19, 11, 0),
            waveHeightMeters: 0.8,
            windSpeedKmh: 20.0,
          ),
        ],
        lastUpdated: fixedNow,
        isFromCache: false,
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Sedang'), findsOneWidget);
    expect(find.text('Ombak 0.8 m  •  Angin 20.0 km/jam'), findsOneWidget);
  });

  testWidgets(
      'Saat offline memakai data tersimpan jika ada, dan menampilkan "Belum ada data" jika tidak ada',
      (WidgetTester tester) async {
    final SurfRepository offlineRepo = SurfRepository(
      apiService: _FailingApiService(),
      storageService: _InMemoryStorageService({
        'a': CachedBeachForecast(
          lastUpdated: fixedNow,
          forecasts: [
            HourlyForecast.fromValues(
              time: DateTime(2026, 12, 19, 11, 0),
              waveHeightMeters: 3.5,
              windSpeedKmh: 5.0,
            ),
          ],
        ),
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          repository: offlineRepo,
          beaches: const [beachA, beachB],
          nowProvider: () => fixedNow,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buruk'), findsOneWidget);
    expect(find.text('Ombak 3.5 m  •  Angin 5.0 km/jam'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
  });
}
