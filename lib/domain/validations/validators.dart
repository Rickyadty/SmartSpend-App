import '../utils/currency.dart';
import '../utils/date_utils.dart';

const double maxTransactionAmount = 999999999999;
const double maxMonthlyAllowance = 999999999999;

final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final RegExp _isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Validation helpers with exact Indonesian messages matching SmartSpend web.
class Validators {
  const Validators._();

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    return null;
  }

  static String? validateRegisterPassword(String? value) {
    final text = value ?? '';
    if (text.length < 8) {
      return 'Kata sandi minimal 8 karakter.';
    }
    if (text.length > 72) {
      return 'Kata sandi maksimal 72 karakter.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (text != password) {
      return 'Konfirmasi kata sandi tidak sama.';
    }
    return null;
  }

  static String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length < 2) {
      return 'Nama tampilan minimal 2 karakter.';
    }
    if (trimmed.length > 80) {
      return 'Nama tampilan maksimal 80 karakter.';
    }
    return null;
  }

  static String? validateMonthlyAllowance(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) {
      return 'Nominal uang saku harus berupa angka.';
    }
    final parsed = parseRupiahInput(raw);
    if (parsed == null || !parsed.isFinite) {
      return 'Nominal uang saku harus berupa angka yang valid.';
    }
    if (parsed < 0) {
      return 'Nominal uang saku tidak boleh negatif.';
    }
    if (parsed > maxMonthlyAllowance) {
      return 'Nominal uang saku melebihi batas yang didukung.';
    }
    return null;
  }

  static String? validateCategoryName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama kategori wajib diisi.';
    }
    if (trimmed.length > 60) {
      return 'Nama kategori maksimal 60 karakter.';
    }
    return null;
  }

  static String? validatePositiveAmount(
    String? value, {
    String label = 'Nominal',
  }) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) {
      return '$label wajib diisi dengan angka.';
    }
    final parsed = parseRupiahInput(raw);
    if (parsed == null || !parsed.isFinite) {
      return '$label tidak valid.';
    }
    if (parsed <= 0) {
      return '$label harus lebih besar dari Rp0.';
    }
    if (parsed > maxTransactionAmount) {
      return '$label melebihi batas yang didukung.';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > 240) {
      return 'Catatan maksimal 240 karakter.';
    }
    return null;
  }

  static String? validateIsoDate(String? value) {
    final trimmed = value?.trim() ?? '';
    if (!_isoDatePattern.hasMatch(trimmed)) {
      return 'Format tanggal harus YYYY-MM-DD.';
    }
    if (!isValidIsoDate(trimmed)) {
      return 'Tanggal tidak valid di kalender.';
    }
    return null;
  }

  static String? validateDateRange(String startDate, String endDate) {
    final startError = validateIsoDate(startDate);
    if (startError != null) {
      return startError;
    }
    final endError = validateIsoDate(endDate);
    if (endError != null) {
      return endError;
    }
    if (endDate.compareTo(startDate) < 0) {
      return 'Tanggal akhir tidak boleh lebih awal dari tanggal mulai.';
    }
    return null;
  }

  static String? validateChatInstruction(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length < 2) {
      return 'Tulis instruksi minimal 2 karakter.';
    }
    if (trimmed.length > 1000) {
      return 'Instruksi maksimal 1000 karakter.';
    }
    return null;
  }
}
