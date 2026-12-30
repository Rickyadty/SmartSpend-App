import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend_mobile/domain/utils/date_utils.dart';

void main() {
  group('date utilities', () {
    test('isValidIsoDate handles leap years accurately', () {
      expect(isValidIsoDate('2024-02-29'), isTrue);
      expect(isValidIsoDate('2026-02-29'), isFalse);
      expect(isValidIsoDate('2026-12-31'), isTrue);
      expect(isValidIsoDate('2026-04-31'), isFalse);
      expect(isValidIsoDate('2026-13-01'), isFalse);
    });

    test('getMonthDateRange computes leap and standard month ends', () {
      expect(getMonthDateRange('2024-02'), (
        startDate: '2024-02-01',
        endDate: '2024-02-29',
      ));
      expect(getMonthDateRange('2026-02'), (
        startDate: '2026-02-01',
        endDate: '2026-02-28',
      ));
      expect(getMonthDateRange('2026-12'), (
        startDate: '2026-12-01',
        endDate: '2026-12-31',
      ));
      expect(getMonthDateRange('2026-15'), isNull);
    });

    test('shiftMonth rolls across years cleanly', () {
      expect(shiftMonth('2026-12', 1), '2027-01');
      expect(shiftMonth('2026-01', -1), '2025-12');
      expect(shiftMonth('2026-06', 2), '2026-08');
    });

    test('Indonesian date and month formatting', () {
      expect(formatTanggalIndonesia('2026-12-24'), '24 Des 2026');
      expect(formatTanggalIndonesia('2026-08-05'), '5 Agu 2026');
      expect(formatBulanIndonesia('2026-12'), 'Desember 2026');
      expect(formatBulanIndonesia('2026-05'), 'Mei 2026');
    });
  });
}
