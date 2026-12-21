/// Mengubah teks koordinat (menerima koma atau titik desimal) menjadi double.
/// Mengembalikan null jika bukan angka valid.
double? parseCoordinate(String? value) {
  if (value == null) {
    return null;
  }
  final String normalized = value.trim().replaceAll(',', '.');
  if (normalized.isEmpty) {
    return null;
  }
  final double? parsed = double.tryParse(normalized);
  if (parsed == null || !parsed.isFinite) {
    return null;
  }
  return parsed;
}

/// Validasi nama pantai: wajib diisi, tidak hanya spasi, maksimal 50 karakter.
String? validateName(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Nama pantai wajib diisi.';
  }
  if (trimmed.length > 50) {
    return 'Nama pantai maksimal 50 karakter.';
  }
  return null;
}

String? _validateCoordinateRange({
  required String? value,
  required String label,
  required double min,
  required double max,
}) {
  if (value == null || value.trim().isEmpty) {
    return '$label wajib diisi.';
  }
  final double? parsed = parseCoordinate(value);
  if (parsed == null || parsed < min || parsed > max) {
    return '$label harus berupa angka antara ${min.toInt()} dan ${max.toInt()}.';
  }
  return null;
}

/// Validasi lintang (latitude): wajib diisi, angka valid dalam rentang -90 s.d. 90.
String? validateLatitude(String? value) {
  return _validateCoordinateRange(
    value: value,
    label: 'Lintang',
    min: -90,
    max: 90,
  );
}

/// Validasi bujur (longitude): wajib diisi, angka valid dalam rentang -180 s.d. 180.
String? validateLongitude(String? value) {
  return _validateCoordinateRange(
    value: value,
    label: 'Bujur',
    min: -180,
    max: 180,
  );
}
