import 'package:flutter_test/flutter_test.dart';
import 'package:info_ombak_surfing/models/beach.dart';
import 'package:info_ombak_surfing/models/hourly_forecast.dart';
import 'package:info_ombak_surfing/providers/beach_provider.dart';
import 'package:info_ombak_surfing/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Beach.toMap & Beach.fromMap', () {
    test('Melakukan konversi bolak-balik (round trip) dengan nilai identik', () {
      const Beach original = Beach(
        id: 'padang_padang',
        name: 'Pantai Padang Padang, Bali',
        latitude: -8.8111,
        longitude: 115.1038,
      );

      final Map<String, dynamic> map = original.toMap();
      final Beach restored = Beach.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.latitude, original.latitude);
      expect(restored.longitude, original.longitude);
    });
  });

  group('BeachProvider & LocalStorageService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
        'Memuat data awal favoriteBeaches saat belum pernah ada data tersimpan',
        () async {
      final LocalStorageService storage = LocalStorageService();
      expect(await storage.loadBeaches(), isNull);

      final BeachProvider provider = BeachProvider(storageService: storage);
      await provider.load();

      expect(provider.isLoading, isFalse);
      expect(provider.beaches.length, favoriteBeaches.length);
      expect(provider.beaches.first.id, favoriteBeaches.first.id);
    });

    test('Menambah pantai lalu data tetap ada setelah dimuat ulang', () async {
      final BeachProvider provider = BeachProvider();
      await provider.load();
      final int initialCount = provider.beaches.length;

      const Beach newBeach = Beach(
        id: 'medewi',
        name: 'Pantai Medewi, Bali',
        latitude: -8.4200,
        longitude: 114.8050,
      );
      await provider.addBeach(newBeach);

      expect(provider.beaches.length, initialCount + 1);
      expect(provider.beaches.last.name, 'Pantai Medewi, Bali');

      // Simulasi aplikasi ditutup dan dibuka ulang dengan provider baru.
      final BeachProvider reloadedProvider = BeachProvider();
      await reloadedProvider.load();

      expect(reloadedProvider.beaches.length, initialCount + 1);
      expect(reloadedProvider.beaches.last.id, 'medewi');
      expect(reloadedProvider.beaches.last.latitude, -8.4200);
    });

    test('Mengubah pantai lalu perubahan tetap ada setelah dimuat ulang',
        () async {
      final BeachProvider provider = BeachProvider();
      await provider.load();

      final Beach target = provider.beaches.first;
      final Beach updated = Beach(
        id: target.id,
        name: 'Pantai Uluwatu Baru',
        latitude: -8.8200,
        longitude: 115.0900,
      );
      await provider.updateBeach(updated);

      expect(provider.beaches.first.name, 'Pantai Uluwatu Baru');

      final BeachProvider reloadedProvider = BeachProvider();
      await reloadedProvider.load();

      expect(reloadedProvider.beaches.first.id, target.id);
      expect(reloadedProvider.beaches.first.name, 'Pantai Uluwatu Baru');
      expect(reloadedProvider.beaches.first.latitude, -8.8200);
    });

    test(
        'Menghapus pantai juga menghapus data prakiraan tersimpan milik pantai itu',
        () async {
      final LocalStorageService storage = LocalStorageService();
      final BeachProvider provider = BeachProvider(storageService: storage);
      await provider.load();

      final Beach target = provider.beaches.first;
      await storage.saveForecast(
        beachId: target.id,
        forecasts: [
          HourlyForecast.fromValues(
            time: DateTime(2026, 12, 21, 10, 0),
            waveHeightMeters: 1.5,
            windSpeedKmh: 10.0,
          ),
        ],
        lastUpdated: DateTime(2026, 12, 21, 10, 0),
      );
      expect(await storage.loadForecast(target.id), isNotNull);

      await provider.deleteBeach(target.id);

      expect(provider.beaches.any((b) => b.id == target.id), isFalse);
      expect(await storage.loadForecast(target.id), isNull);

      final BeachProvider reloadedProvider = BeachProvider(
        storageService: storage,
      );
      await reloadedProvider.load();

      expect(reloadedProvider.beaches.any((b) => b.id == target.id), isFalse);
    });

    test(
        'Daftar kosong yang sengaja disimpan tidak tertimpa ulang oleh data awal',
        () async {
      final BeachProvider provider = BeachProvider();
      await provider.load();

      for (final Beach beach in List<Beach>.from(provider.beaches)) {
        await provider.deleteBeach(beach.id);
      }
      expect(provider.beaches, isEmpty);

      final BeachProvider reloadedProvider = BeachProvider();
      await reloadedProvider.load();

      expect(reloadedProvider.beaches, isEmpty);
    });
  });
}
