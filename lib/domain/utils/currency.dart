import '../models/enums.dart';

final RegExp _decimalPattern = RegExp(r'^-?\d+(\.\d+)?$');

/// Converts a numeric Rupiah amount into exact integer cents.
int toCents(num amount) {
  if (!amount.isFinite) {
    throw const FormatException('Nominal harus berupa angka yang valid.');
  }
  final value = amount.toDouble();
  final cents = (value * 100).round();
  return cents == 0 ? 0 : cents;
}

/// Converts a decimal string (e.g. "125000.50") into exact integer cents using BigInt.
int parseCentsFromString(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || !_decimalPattern.hasMatch(trimmed)) {
    throw const FormatException('Format nominal tidak valid.');
  }

  final isNegative = trimmed.startsWith('-');
  final unsigned = isNegative ? trimmed.substring(1) : trimmed;
  final parts = unsigned.split('.');
  final integerPart = parts[0];
  final fractionalPart = parts.length > 1 ? parts[1] : '';

  final paddedFraction = '${fractionalPart}000'.substring(0, 3);
  final baseCentsStr = '$integerPart${paddedFraction.substring(0, 2)}';
  final roundingDigit = int.parse(paddedFraction.substring(2, 3));

  var centsBig = BigInt.parse(baseCentsStr);
  if (roundingDigit >= 5) {
    centsBig += BigInt.one;
  }
  if (isNegative) {
    centsBig = -centsBig;
  }

  if (!centsBig.isValidInt) {
    throw const FormatException('Nominal melebihi batas aman perhitungan.');
  }
  final cents = centsBig.toInt();
  return cents == 0 ? 0 : cents;
}

/// Converts integer cents back into decimal Rupiah.
double fromCents(int cents) {
  final value = cents / 100.0;
  return value == 0 ? 0 : value;
}

String _groupThousandsId(String digits) {
  final buffer = StringBuffer();
  final length = digits.length;
  for (var i = 0; i < length; i++) {
    if (i > 0 && (length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Formats Rupiah matching SmartSpend web convention (e.g. `Rp1.250.000`).
/// Shows 2 decimal digits only when cents are non-zero (`Rp12.500,50`).
String formatRupiah(num amount) {
  final cents = toCents(amount);
  final isNegative = cents < 0;
  final absCents = cents.abs();
  final wholePart = absCents ~/ 100;
  final fracPart = absCents % 100;

  final formattedWhole = _groupThousandsId(wholePart.toString());
  final formatted = fracPart == 0
      ? formattedWhole
      : '$formattedWhole,${fracPart.toString().padLeft(2, '0')}';

  return '${isNegative ? '-' : ''}Rp$formatted';
}

/// Formats a signed Rupiah string (`+Rp1.500.000` or `-Rp45.000`).
String formatSignedRupiah(num amount, TransactionType type) {
  final absCents = toCents(amount).abs();
  final sign = type == TransactionType.income ? '+' : '-';
  return '$sign${formatRupiah(fromCents(absCents))}';
}

/// Formats compact chart axis ticks in Indonesian units (`1,5jt`, `500rb`, `0`).
String formatAxisCompact(num value) {
  final absVal = value.abs();
  final prefix = value < 0 ? '-' : '';
  if (absVal >= 1000000) {
    final millions = absVal / 1000000.0;
    final rounded = (millions * 10).round() / 10.0;
    final formatted = rounded == rounded.truncateToDouble()
        ? rounded.toInt().toString()
        : rounded.toStringAsFixed(1).replaceAll('.', ',');
    return '$prefix${formatted}jt';
  }
  if (absVal >= 1000) {
    final thousands = (absVal / 1000.0).round();
    return '$prefix${thousands}rb';
  }
  return '$prefix${absVal.round()}';
}

/// Formats a percentage with up to 1 decimal place using Indonesian comma separator.
String formatPercentId(double value) {
  final rounded = (value * 10).round() / 10.0;
  if (rounded == rounded.truncateToDouble()) {
    return '${rounded.toInt()}%';
  }
  return '${rounded.toStringAsFixed(1).replaceAll('.', ',')}%';
}

/// Parses Indonesian-formatted Rupiah input (`Rp1.250.000`, `1250000`, `12.500,50`).
double? parseRupiahInput(String raw) {
  var cleaned = raw.trim();
  if (cleaned.isEmpty) {
    return null;
  }
  cleaned = cleaned
      .replaceAll(RegExp(r'[Rr][Pp]'), '')
      .replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    return null;
  }

  if (cleaned.contains(',')) {
    // Indonesian decimal comma: dots are thousand separators.
    cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
  } else {
    final dotCount = '.'.allMatches(cleaned).length;
    if (dotCount > 1) {
      cleaned = cleaned.replaceAll('.', '');
    } else if (dotCount == 1) {
      final afterDot = cleaned.split('.')[1];
      if (afterDot.length == 3) {
        // Treat single dot followed by 3 digits as thousand separator (e.g. "50.000").
        cleaned = cleaned.replaceAll('.', '');
      }
    }
  }

  final parsed = double.tryParse(cleaned);
  if (parsed == null || !parsed.isFinite) {
    return null;
  }
  return parsed;
}
