/// Kategori penilaian kondisi surfing.
enum SurfCondition {
  bagus('Bagus', 3),
  sedang('Sedang', 2),
  buruk('Buruk', 1);

  const SurfCondition(this.label, this.priority);

  /// Label tampilan dalam bahasa Indonesia.
  final String label;

  /// Urutan prioritas (semakin besar semakin baik).
  final int priority;
}

/// Fungsi murni untuk menilai kondisi surfing berdasarkan tinggi ombak (meter)
/// dan kecepatan angin (km/jam).
///
/// Aturan bisnis:
/// - Bagus : tinggi ombak 1,0 s.d. 2,5 m (inklusif) DAN angin < 15 km/jam.
/// - Sedang: tidak Bagus, tetapi tinggi ombak 0,5 s.d. 3,0 m (inklusif)
///           DAN angin < 25 km/jam.
/// - Buruk : selain dua kondisi di atas.
SurfCondition evaluateSurfCondition({
  required double waveHeightMeters,
  required double windSpeedKmh,
}) {
  if (waveHeightMeters.isNaN ||
      windSpeedKmh.isNaN ||
      waveHeightMeters < 0 ||
      windSpeedKmh < 0) {
    return SurfCondition.buruk;
  }

  final bool isBagus = waveHeightMeters >= 1.0 &&
      waveHeightMeters <= 2.5 &&
      windSpeedKmh < 15.0;
  if (isBagus) {
    return SurfCondition.bagus;
  }

  final bool isSedang = waveHeightMeters >= 0.5 &&
      waveHeightMeters <= 3.0 &&
      windSpeedKmh < 25.0;
  if (isSedang) {
    return SurfCondition.sedang;
  }

  return SurfCondition.buruk;
}

/// Representasi minimal data prakiraan per jam untuk kebutuhan logika murni.
abstract interface class ForecastEntry {
  DateTime get time;
  SurfCondition get condition;
}

/// Fungsi murni untuk menentukan jam terbaik pada hari ini.
///
/// Memilih prakiraan pada tanggal [referenceDate] (default: hari ini)
/// dengan kondisi terbaik (`Bagus > Sedang > Buruk`).
/// Jika terdapat beberapa jam dengan kondisi yang sama, dipilih yang paling pagi.
T? findBestHourToday<T extends ForecastEntry>(
  List<T> forecasts, {
  DateTime? referenceDate,
}) {
  final DateTime today = referenceDate ?? DateTime.now();

  final List<T> todayForecasts = forecasts
      .where((entry) =>
          entry.time.year == today.year &&
          entry.time.month == today.month &&
          entry.time.day == today.day)
      .toList();

  if (todayForecasts.isEmpty) {
    return null;
  }

  T best = todayForecasts.first;
  for (final T entry in todayForecasts.skip(1)) {
    final int priorityDiff =
        entry.condition.priority.compareTo(best.condition.priority);
    if (priorityDiff > 0) {
      best = entry;
    } else if (priorityDiff == 0 && entry.time.isBefore(best.time)) {
      best = entry;
    }
  }

  return best;
}

/// Fungsi murni untuk mencari prakiraan untuk jam yang sedang berlangsung
/// pada [referenceTime] (default: waktu saat ini).
T? findCurrentHourForecast<T extends ForecastEntry>(
  List<T> forecasts, {
  DateTime? referenceTime,
}) {
  final DateTime now = referenceTime ?? DateTime.now();
  for (final T entry in forecasts) {
    if (entry.time.year == now.year &&
        entry.time.month == now.month &&
        entry.time.day == now.day &&
        entry.time.hour == now.hour) {
      return entry;
    }
  }
  return null;
}
