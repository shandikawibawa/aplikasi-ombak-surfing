import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:info_ombak_surfing/models/beach.dart';
import 'package:info_ombak_surfing/models/hourly_forecast.dart';
import 'package:info_ombak_surfing/providers/beach_provider.dart';
import 'package:info_ombak_surfing/screens/home_screen.dart';
import 'package:info_ombak_surfing/services/local_storage_service.dart';
import 'package:info_ombak_surfing/services/surf_api_service.dart';
import 'package:info_ombak_surfing/services/surf_repository.dart';
import 'package:provider/provider.dart';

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
  _InMemoryStorageService({
    List<Beach>? initialBeaches,
    Map<String, CachedBeachForecast>? cache,
  })  : _beaches = initialBeaches,
        _cache = cache ?? {};

  List<Beach>? _beaches;
  final Map<String, CachedBeachForecast> _cache;

  @override
  Future<List<Beach>?> loadBeaches() async => _beaches;

  @override
  Future<void> saveBeaches(List<Beach> beaches) async {
    _beaches = List<Beach>.from(beaches);
  }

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

    final BeachProvider beachProvider = BeachProvider(
      storageService: _InMemoryStorageService(
        initialBeaches: const [beachA, beachB],
      ),
    );
    await beachProvider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>.value(
        value: beachProvider,
        child: MaterialApp(
          home: HomeScreen(
            repository: repo,
            nowProvider: () => fixedNow,
          ),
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
    final _InMemoryStorageService storage = _InMemoryStorageService(
      initialBeaches: const [beachA, beachB],
      cache: {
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
      },
    );

    final SurfRepository offlineRepo = SurfRepository(
      apiService: _FailingApiService(),
      storageService: storage,
    );

    final BeachProvider beachProvider = BeachProvider(storageService: storage);
    await beachProvider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>.value(
        value: beachProvider,
        child: MaterialApp(
          home: HomeScreen(
            repository: offlineRepo,
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buruk'), findsOneWidget);
    expect(find.text('Ombak 3.5 m  •  Angin 5.0 km/jam'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
  });

  testWidgets(
      'Menampilkan empty state saat daftar pantai dari BeachProvider kosong',
      (WidgetTester tester) async {
    final BeachProvider beachProvider = BeachProvider(
      storageService: _InMemoryStorageService(initialBeaches: const []),
    );
    await beachProvider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>.value(
        value: beachProvider,
        child: MaterialApp(
          home: HomeScreen(
            repository: _FakeSurfRepository({}),
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('Belum ada pantai favorit. Tekan + untuk menambah.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Memuat prakiraan setelah BeachProvider selesai load() secara asinkron',
      (WidgetTester tester) async {
    final _InMemoryStorageService storage = _InMemoryStorageService(
      initialBeaches: const [beachA, beachB],
    );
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
      'b': () async => BeachForecastResult(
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
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>(
        create: (_) => BeachProvider(storageService: storage)..load(),
        child: MaterialApp(
          home: HomeScreen(
            repository: repo,
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bagus'), findsOneWidget);
    expect(find.text('Sedang'), findsOneWidget);
    expect(find.text('Belum ada data'), findsNothing);
  });

  testWidgets(
      'Mengambil prakiraan untuk pantai baru saat daftar pantai di BeachProvider bertambah',
      (WidgetTester tester) async {
    final _InMemoryStorageService storage = _InMemoryStorageService(
      initialBeaches: const [beachA],
    );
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
      'b': () async => BeachForecastResult(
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
    });

    final BeachProvider beachProvider = BeachProvider(storageService: storage);
    await beachProvider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>.value(
        value: beachProvider,
        child: MaterialApp(
          home: HomeScreen(
            repository: repo,
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bagus'), findsOneWidget);

    await beachProvider.addBeach(beachB);
    await tester.pumpAndSettle();

    expect(find.text('Pantai B'), findsOneWidget);
    expect(find.text('Sedang'), findsOneWidget);
  });
}
