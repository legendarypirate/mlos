import '../constants/payroll_banks.dart';

class BankAccountValidator {
  static const defaultBankName = PayrollBanks.defaultBankName;
  static const accountLength = 10;

  static bool isValid(String? value) {
    if (value == null) return false;
    final digits = value.trim();
    if (digits.length != accountLength) return false;
    return RegExp(r'^\d{10}$').hasMatch(digits);
  }
}
