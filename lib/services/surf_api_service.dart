import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/beach.dart';
import '../models/hourly_forecast.dart';

/// Exception khusus untuk kegagalan pengambilan data dari API Open-Meteo.
class SurfApiException implements Exception {
  const SurfApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service untuk mengambil data ombak (Open-Meteo Marine) dan
/// kecepatan angin (Open-Meteo Forecast) lalu menggabungkannya per jam.
class SurfApiService {
  SurfApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 15);

  Future<List<HourlyForecast>> fetchForecast(Beach beach) async {
    final Uri marineUri = Uri.parse(
      'https://marine-api.open-meteo.com/v1/marine'
      '?latitude=${beach.latitude}'
      '&longitude=${beach.longitude}'
      '&hourly=wave_height'
      '&timezone=auto'
      '&forecast_days=2',
    );

    final Uri windUri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${beach.latitude}'
      '&longitude=${beach.longitude}'
      '&hourly=wind_speed_10m'
      '&wind_speed_unit=kmh'
      '&timezone=auto'
      '&forecast_days=2',
    );

    try {
      final List<http.Response> responses = await _fetchWithRetry(
        marineUri: marineUri,
        windUri: windUri,
      );

      final http.Response marineResponse = responses[0];
      final http.Response windResponse = responses[1];

      if (marineResponse.statusCode != 200) {
        throw SurfApiException(
          'Gagal mengambil data ombak dari server (kode ${marineResponse.statusCode}).',
        );
      }
      if (windResponse.statusCode != 200) {
        throw SurfApiException(
          'Gagal mengambil data angin dari server (kode ${windResponse.statusCode}).',
        );
      }

      final Map<String, double> waveByTime = _parseHourlySeries(
        marineResponse.body,
        valueKey: 'wave_height',
      );
      final Map<String, double> windByTime = _parseHourlySeries(
        windResponse.body,
        valueKey: 'wind_speed_10m',
      );

      final List<HourlyForecast> merged = [];
      for (final MapEntry<String, double> entry in waveByTime.entries) {
        final double? windSpeed = windByTime[entry.key];
        if (windSpeed == null) {
          continue;
        }
        final DateTime? parsedTime = DateTime.tryParse(entry.key);
        if (parsedTime == null) {
          continue;
        }
        merged.add(
          HourlyForecast.fromValues(
            time: parsedTime,
            waveHeightMeters: entry.value,
            windSpeedKmh: windSpeed,
          ),
        );
      }

      merged.sort((a, b) => a.time.compareTo(b.time));

      if (merged.isEmpty) {
        throw const SurfApiException(
          'Data prakiraan ombak dan angin tidak tersedia untuk lokasi pantai ini.',
        );
      }

      return merged;
    } on SurfApiException {
      rethrow;
    } on TimeoutException {
      throw const SurfApiException(
        'Waktu koneksi ke server habis. Silakan coba beberapa saat lagi.',
      );
    } on http.ClientException {
      throw const SurfApiException(
        'Gagal menghubungi server prakiraan cuaca. Periksa koneksi internet Anda.',
      );
    } on FormatException {
      throw const SurfApiException(
        'Format respons data dari server tidak valid.',
      );
    } catch (e) {
      if (e.toString().contains('SocketException')) {
        throw const SurfApiException(
          'Tidak ada koneksi internet. Pastikan perangkat terhubung ke jaringan.',
        );
      }
      throw const SurfApiException(
        'Terjadi kesalahan tak terduga saat memuat data prakiraan.',
      );
    }
  }

  Future<List<http.Response>> _fetchWithRetry({
    required Uri marineUri,
    required Uri windUri,
  }) async {
    const int maxAttempts = 2;
    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      final List<http.Response> responses = await Future.wait([
        _client.get(marineUri).timeout(_timeout),
        _client.get(windUri).timeout(_timeout),
      ]);

      final bool isRateLimited =
          responses[0].statusCode == 429 || responses[1].statusCode == 429;
      if (!isRateLimited || attempt == maxAttempts - 1) {
        return responses;
      }

      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    throw const SurfApiException('Gagal menghubungi server prakiraan.');
  }

  Map<String, double> _parseHourlySeries(
    String responseBody, {
    required String valueKey,
  }) {
    final dynamic decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respons JSON bukan objek.');
    }

    final dynamic hourly = decoded['hourly'];
    if (hourly is! Map<String, dynamic>) {
      throw const FormatException('Bagian "hourly" tidak ditemukan.');
    }

    final dynamic rawTimes = hourly['time'];
    final dynamic rawValues = hourly[valueKey];
    if (rawTimes is! List || rawValues is! List) {
      throw FormatException('Data "$valueKey" tidak sesuai format.');
    }

    final int count =
        rawTimes.length < rawValues.length ? rawTimes.length : rawValues.length;
    final Map<String, double> result = {};

    for (int i = 0; i < count; i++) {
      final dynamic timeItem = rawTimes[i];
      final dynamic valueItem = rawValues[i];
      if (timeItem is String && valueItem is num) {
        result[timeItem] = valueItem.toDouble();
      }
    }

    return result;
  }
}
