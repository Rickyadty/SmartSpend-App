import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend_mobile/domain/models/enums.dart';
import 'package:smartspend_mobile/domain/utils/currency.dart';

void main() {
  group('currency utilities', () {
    test('toCents and fromCents preserve exact values', () {
      expect(toCents(1250000), 125000000);
      expect(toCents(12500.5), 1250050);
      expect(toCents(-0.0), 0);
      expect(fromCents(1250050), 12500.5);
      expect(fromCents(0), 0);
      expect(() => toCents(double.nan), throwsFormatException);
      expect(() => toCents(double.infinity), throwsFormatException);
    });

    test('parseCentsFromString handles rounding via BigInt', () {
      expect(parseCentsFromString('1250000'), 125000000);
      expect(parseCentsFromString('12.345'), 1235);
      expect(parseCentsFromString('-500.25'), -50025);
      expect(parseCentsFromString('0.004'), 0);
      expect(() => parseCentsFromString('abc'), throwsFormatException);
    });

    test('formatRupiah formats Indonesian convention', () {
      expect(formatRupiah(0), 'Rp0');
      expect(formatRupiah(1250000), 'Rp1.250.000');
      expect(formatRupiah(-50000), '-Rp50.000');
      expect(formatRupiah(12500.5), 'Rp12.500,50');
    });

    test('formatSignedRupiah adds sign for income and expense', () {
      expect(
        formatSignedRupiah(1500000, TransactionType.income),
        '+Rp1.500.000',
      );
      expect(formatSignedRupiah(45000, TransactionType.expense), '-Rp45.000');
    });

    test('formatAxisCompact uses rb and jt suffixes', () {
      expect(formatAxisCompact(0), '0');
      expect(formatAxisCompact(500000), '500rb');
      expect(formatAxisCompact(1500000), '1,5jt');
      expect(formatAxisCompact(2000000), '2jt');
    });

    test('parseRupiahInput handles Indonesian user formatting', () {
      expect(parseRupiahInput('Rp1.250.000'), 1250000);
      expect(parseRupiahInput('50.000'), 50000);
      expect(parseRupiahInput('12.500,50'), 12500.5);
      expect(parseRupiahInput('150000'), 150000);
      expect(parseRupiahInput(''), isNull);
      expect(parseRupiahInput('abc'), isNull);
    });
  });
}
