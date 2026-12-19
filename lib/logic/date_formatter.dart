const List<String> _indonesianMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Memformat jam menjadi HH:mm, misalnya "08:00".
String formatHour(DateTime dateTime) {
  return '${_twoDigits(dateTime.hour)}:${_twoDigits(dateTime.minute)}';
}

/// Memformat tanggal singkat, misalnya "03 Des 2026".
String formatDate(DateTime dateTime) {
  final String month = _indonesianMonths[dateTime.month - 1];
  return '${_twoDigits(dateTime.day)} $month ${dateTime.year}';
}

/// Memformat tanggal dan waktu lengkap, misalnya "03 Des 2026, 10:45".
String formatDateTime(DateTime dateTime) {
  return '${formatDate(dateTime)}, ${formatHour(dateTime)}';
}

/// Memformat judul hari untuk pengelompokan prakiraan ("Hari Ini", "Besok", dst.).
String formatDayLabel(DateTime date, {DateTime? referenceDate}) {
  final DateTime now = referenceDate ?? DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime target = DateTime(date.year, date.month, date.day);
  final int dayDiff = target.difference(today).inDays;

  if (dayDiff == 0) {
    return 'Hari Ini (${formatDate(date)})';
  }
  if (dayDiff == 1) {
    return 'Besok (${formatDate(date)})';
  }
  return formatDate(date);
}
