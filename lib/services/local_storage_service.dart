import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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

/// Service untuk menyimpan dan membaca prakiraan terakhir di perangkat
/// menggunakan SharedPreferences agar tetap bisa dilihat saat offline.
class LocalStorageService {
  static const String _keyPrefix = 'surf_forecast_cache_';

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
    await prefs.setString('$_keyPrefix$beachId', jsonEncode(payload));
  }

  Future<CachedBeachForecast?> loadForecast(String beachId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString('$_keyPrefix$beachId');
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
}
