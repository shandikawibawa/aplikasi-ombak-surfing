import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:info_ombak_surfing/models/beach.dart';
import 'package:info_ombak_surfing/models/hourly_forecast.dart';
import 'package:info_ombak_surfing/providers/beach_provider.dart';
import 'package:info_ombak_surfing/screens/beach_form_screen.dart';
import 'package:info_ombak_surfing/screens/home_screen.dart';
import 'package:info_ombak_surfing/screens/surf_guide_screen.dart';
import 'package:info_ombak_surfing/services/local_storage_service.dart';
import 'package:info_ombak_surfing/services/surf_repository.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSurfRepository extends SurfRepository {
  int fetchCount = 0;

  @override
  Future<BeachForecastResult> getForecast(Beach beach) async {
    fetchCount++;
    return BeachForecastResult(
      forecasts: [
        HourlyForecast.fromValues(
          time: DateTime(2026, 12, 21, 11, 0),
          waveHeightMeters: 1.5,
          windSpeedKmh: 10.0,
        ),
      ],
      lastUpdated: DateTime(2026, 12, 21, 11, 0),
      isFromCache: false,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Navigasi dari HomeScreen ke SurfGuideScreen dan BeachFormScreen',
      (WidgetTester tester) async {
    final BeachProvider provider = BeachProvider(
      storageService: LocalStorageService(),
    );
    await provider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>.value(
        value: provider,
        child: MaterialApp(
          home: HomeScreen(
            repository: _FakeSurfRepository(),
            nowProvider: () => DateTime(2026, 12, 21, 11, 30),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Buka layar Panduan Kondisi dari ikon info.
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.byType(SurfGuideScreen), findsOneWidget);
    expect(find.text('Panduan Kondisi'), findsOneWidget);
    expect(find.text('Kriteria Penilaian Surfing'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Buka BeachFormScreen dari tombol + lalu uji validasi dan simpan.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(BeachFormScreen), findsOneWidget);
    expect(find.text('Tambah Pantai'), findsOneWidget);

    // Submit kosong memunculkan pesan error validasi.
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Nama pantai wajib diisi.'), findsOneWidget);
    expect(find.text('Lintang wajib diisi.'), findsOneWidget);
    expect(find.text('Bujur wajib diisi.'), findsOneWidget);

    // Isi data valid (dengan koma desimal) dan simpan.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Pantai'),
      'Pantai Balangan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Lintang (Latitude)'),
      '-8,7917',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Bujur (Longitude)'),
      '115,1235',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pantai Balangan'),
      200,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Pantai Balangan'), findsOneWidget);
  });

  testWidgets('Ubah dan hapus pantai dari BeachDetailScreen',
      (WidgetTester tester) async {
    final _FakeSurfRepository repo = _FakeSurfRepository();
    final BeachProvider provider = BeachProvider(
      storageService: LocalStorageService(),
    );
    await provider.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<BeachProvider>.value(
        value: provider,
        child: MaterialApp(
          home: HomeScreen(
            repository: repo,
            nowProvider: () => DateTime(2026, 12, 21, 11, 30),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final int initialCount = provider.beaches.length;
    final String firstBeachName = provider.beaches.first.name;

    await tester.tap(find.text(firstBeachName));
    await tester.pumpAndSettle();

    final int fetchesBeforeEdit = repo.fetchCount;

    // Ubah nama dan koordinat dari AppBar BeachDetailScreen.
    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Pantai'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Pantai'),
      'Pantai Uluwatu Edit',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Lintang (Latitude)'),
      '-8.8200',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Pantai Uluwatu Edit'), findsOneWidget);
    expect(find.text('Koordinat: -8.8200, 115.0884'), findsOneWidget);
    expect(repo.fetchCount, greaterThan(fetchesBeforeEdit));

    // Hapus pantai dengan dialog konfirmasi.
    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pantai ini?'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(provider.beaches.length, initialCount - 1);
    expect(find.text('Pantai Uluwatu Edit'), findsNothing);
  });
}
