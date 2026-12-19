import '../logic/surf_evaluator.dart';

/// Model prakiraan ombak dan angin per jam yang sudah digabungkan dan dinilai.
class HourlyForecast implements ForecastEntry {
  const HourlyForecast({
    required this.time,
    required this.waveHeightMeters,
    required this.windSpeedKmh,
    required this.condition,
  });

  @override
  final DateTime time;
  final double waveHeightMeters;
  final double windSpeedKmh;

  @override
  final SurfCondition condition;

  factory HourlyForecast.fromValues({
    required DateTime time,
    required double waveHeightMeters,
    required double windSpeedKmh,
  }) {
    return HourlyForecast(
      time: time,
      waveHeightMeters: waveHeightMeters,
      windSpeedKmh: windSpeedKmh,
      condition: evaluateSurfCondition(
        waveHeightMeters: waveHeightMeters,
        windSpeedKmh: windSpeedKmh,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'time': time.toIso8601String(),
      'waveHeightMeters': waveHeightMeters,
      'windSpeedKmh': windSpeedKmh,
    };
  }

  factory HourlyForecast.fromJson(Map<String, dynamic> json) {
    final DateTime time = DateTime.parse(json['time'] as String);
    final double waveHeight = (json['waveHeightMeters'] as num).toDouble();
    final double windSpeed = (json['windSpeedKmh'] as num).toDouble();
    return HourlyForecast.fromValues(
      time: time,
      waveHeightMeters: waveHeight,
      windSpeedKmh: windSpeed,
    );
  }
}

/// Hasil pengambilan data prakiraan beserta status cache & waktu pembaruan.
class BeachForecastResult {
  const BeachForecastResult({
    required this.forecasts,
    required this.lastUpdated,
    required this.isFromCache,
    this.errorMessage,
  });

  final List<HourlyForecast> forecasts;
  final DateTime lastUpdated;
  final bool isFromCache;
  final String? errorMessage;
}
