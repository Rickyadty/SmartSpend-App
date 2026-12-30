import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend_mobile/domain/validations/validators.dart';

void main() {
  group('Validators', () {
    test('auth validations', () {
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid'), isNotNull);
      expect(Validators.validateEmail('budi@kampus.ac.id'), isNull);

      expect(Validators.validateLoginPassword(''), isNotNull);
      expect(Validators.validateLoginPassword('x'), isNull);

      expect(Validators.validateRegisterPassword('1234567'), isNotNull);
      expect(Validators.validateRegisterPassword('12345678'), isNull);

      expect(Validators.validateConfirmPassword('a', 'b'), isNotNull);
      expect(
        Validators.validateConfirmPassword('secret12', 'secret12'),
        isNull,
      );
    });

    test('profile, category, transaction, budget, and chat validations', () {
      expect(Validators.validateFullName('A'), isNotNull);
      expect(Validators.validateFullName('Budi'), isNull);

      expect(Validators.validateMonthlyAllowance('-1'), isNotNull);
      expect(Validators.validateMonthlyAllowance('0'), isNull);
      expect(Validators.validateMonthlyAllowance('2.500.000'), isNull);

      expect(Validators.validateCategoryName(''), isNotNull);
      expect(Validators.validateCategoryName('Kopi'), isNull);

      expect(Validators.validatePositiveAmount('0'), isNotNull);
      expect(Validators.validatePositiveAmount('-100'), isNotNull);
      expect(Validators.validatePositiveAmount('25.000'), isNull);

      expect(
        Validators.validateDateRange('2026-12-10', '2026-12-01'),
        isNotNull,
      );
      expect(Validators.validateDateRange('2026-12-01', '2026-12-31'), isNull);

      expect(Validators.validateChatInstruction('a'), isNotNull);
      expect(Validators.validateChatInstruction('Evaluasi budget'), isNull);
    });
  });
}
