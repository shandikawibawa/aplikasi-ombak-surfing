import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/beach.dart';
import '../models/hourly_forecast.dart';

/// Data prakiraan yang tersimpan di penyimpanan lokal perangkat.
class CachedBeachForecast {
  const CachedBeachForecast({
    required this.forecasts,
    required this.lastUpdated,
  });

  final List<HourlyForecast> forecasts;
  final DateTime lastUpdated;
}

/// Service untuk menyimpan dan membaca data pantai serta prakiraan terakhir
/// di perangkat menggunakan SharedPreferences agar tetap ada setelah aplikasi ditutup.
class LocalStorageService {
  static const String _forecastKeyPrefix = 'surf_forecast_cache_';
  static const String _beachesKey = 'favorite_beaches_list';

  /// Menyimpan daftar pantai favorit ke SharedPreferences dalam format JSON.
  Future<void> saveBeaches(List<Beach> beaches) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> encodedList =
        beaches.map((b) => b.toMap()).toList();
    await prefs.setString(_beachesKey, jsonEncode(encodedList));
  }

  /// Membaca daftar pantai favorit dari SharedPreferences.
  /// Mengembalikan null jika belum pernah ada data tersimpan, sehingga pemanggil
  /// bisa membedakan "belum pernah disimpan" dengan daftar kosong `[]` yang
  /// sengaja disimpan saat semua pantai dihapus.
  Future<List<Beach>?> loadBeaches() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_beachesKey)) {
      return null;
    }

    final String? raw = prefs.getString(_beachesKey);
    if (raw == null) {
      return null;
    }

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List) {
        return null;
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Beach.fromMap)
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan prakiraan ombak dan angin terakhir untuk satu pantai.
  Future<void> saveForecast({
    required String beachId,
    required List<HourlyForecast> forecasts,
    required DateTime lastUpdated,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> payload = {
      'lastUpdated': lastUpdated.toIso8601String(),
      'forecasts': forecasts.map((f) => f.toJson()).toList(),
    };
    await prefs.setString('$_forecastKeyPrefix$beachId', jsonEncode(payload));
  }

  /// Membaca prakiraan terakhir yang tersimpan untuk satu pantai.
  Future<CachedBeachForecast?> loadForecast(String beachId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString('$_forecastKeyPrefix$beachId');
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final String? updatedStr = decoded['lastUpdated'] as String?;
      final dynamic rawForecasts = decoded['forecasts'];
      if (updatedStr == null || rawForecasts is! List) {
        return null;
      }

      final DateTime? lastUpdated = DateTime.tryParse(updatedStr);
      if (lastUpdated == null) {
        return null;
      }

      final List<HourlyForecast> forecasts = rawForecasts
          .whereType<Map<String, dynamic>>()
          .map(HourlyForecast.fromJson)
          .toList();

      if (forecasts.isEmpty) {
        return null;
      }

      return CachedBeachForecast(
        forecasts: forecasts,
        lastUpdated: lastUpdated,
      );
    } catch (_) {
      return null;
    }
  }

  /// Menghapus prakiraan tersimpan milik pantai tertentu (saat pantai dihapus).
  Future<void> deleteForecast(String beachId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_forecastKeyPrefix$beachId');
  }
}
