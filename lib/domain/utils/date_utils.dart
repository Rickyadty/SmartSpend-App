const List<String> _monthShortId = <String>[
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

const List<String> _monthLongId = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

final RegExp _isoDateRegex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final RegExp _monthRegex = RegExp(r'^(\d{4})-(\d{2})$');

String _pad2(int value) => value.toString().padLeft(2, '0');

/// Returns today's local date as `YYYY-MM-DD`.
String getTodayIsoDate([DateTime? now]) {
  final target = now ?? DateTime.now();
  return '${target.year}-${_pad2(target.month)}-${_pad2(target.day)}';
}

/// Returns the current local month as `YYYY-MM`.
String getCurrentMonthValue([DateTime? now]) {
  final target = now ?? DateTime.now();
  return '${target.year}-${_pad2(target.month)}';
}

/// Checks whether a `YYYY-MM-DD` string is a real calendar date (handles leap years).
bool isValidIsoDate(String value) {
  final match = _isoDateRegex.firstMatch(value.trim());
  if (match == null) {
    return false;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day;
}

/// Computes the inclusive start and end ISO dates for a `YYYY-MM` period.
({String startDate, String endDate})? getMonthDateRange(String monthValue) {
  final match = _monthRegex.firstMatch(monthValue.trim());
  if (match == null) {
    return null;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  if (year < 1900 || year > 2100 || month < 1 || month > 12) {
    return null;
  }

  final lastDay = DateTime.utc(year, month + 1, 0).day;
  return (
    startDate: '$year-${_pad2(month)}-01',
    endDate: '$year-${_pad2(month)}-${_pad2(lastDay)}',
  );
}

/// Shifts a `YYYY-MM` period by [deltaMonths] months.
String shiftMonth(String monthValue, int deltaMonths) {
  final match = _monthRegex.firstMatch(monthValue.trim());
  if (match == null) {
    return getCurrentMonthValue();
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final totalMonths = year * 12 + (month - 1) + deltaMonths;
  final nextYear = totalMonths ~/ 12;
  final nextMonth = (totalMonths % 12) + 1;
  return '$nextYear-${_pad2(nextMonth)}';
}

/// Formats `YYYY-MM-DD` as `"24 Des 2026"` without timezone shift.
String formatTanggalIndonesia(String isoDate) {
  final match = _isoDateRegex.firstMatch(isoDate.trim());
  if (match == null) {
    return isoDate;
  }
  final year = int.parse(match.group(1)!);
  final monthIndex = int.parse(match.group(2)!) - 1;
  final day = int.parse(match.group(3)!);
  if (monthIndex < 0 || monthIndex >= _monthShortId.length) {
    return isoDate;
  }
  return '$day ${_monthShortId[monthIndex]} $year';
}

/// Formats `YYYY-MM` as `"Desember 2026"` without timezone shift.
String formatBulanIndonesia(String monthValue) {
  final match = _monthRegex.firstMatch(monthValue.trim());
  if (match == null) {
    return monthValue;
  }
  final year = int.parse(match.group(1)!);
  final monthIndex = int.parse(match.group(2)!) - 1;
  if (monthIndex < 0 || monthIndex >= _monthLongId.length) {
    return monthValue;
  }
  return '${_monthLongId[monthIndex]} $year';
}

/// Formats an ISO-8601 timestamp as `"24 Des 2026, 14.30"`.
String? formatDateTimeIndonesia(String? iso) {
  if (iso == null || iso.trim().isEmpty) {
    return null;
  }
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) {
    return null;
  }
  final local = parsed.toLocal();
  final monthName = _monthShortId[local.month - 1];
  return '${local.day} $monthName ${local.year}, '
      '${_pad2(local.hour)}.${_pad2(local.minute)}';
}

/// Formats a [DateTime] into `YYYY-MM-DD`.
String formatIsoDate(DateTime date) {
  return '${date.year}-${_pad2(date.month)}-${_pad2(date.day)}';
}

/// Parses `YYYY-MM-DD` to a local [DateTime] (returns null if invalid).
DateTime? parseIsoDate(String isoDate) {
  if (!isValidIsoDate(isoDate)) {
    return null;
  }
  final parts = isoDate.trim().split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}
