import 'package:flutter/material.dart';

import '../constants/payroll_banks.dart';
import 'payroll_bank_badge.dart';

/// Backward-compatible aliases for Khan-only imports.
@Deprecated('Use PayrollBankBadge and PayrollBanks instead')
class KhanBankBrand {
  KhanBankBrand._();

  static const Color green = Color(0xFF00843D);
  static const Color greenLight = Color(0xFF00A651);
  static const String logoAsset = 'assets/logo_khan.png';
  static const String bankName = PayrollBanks.defaultBankName;
}

@Deprecated('Use PayrollBankBadge instead')
class KhanBankBadge extends StatelessWidget {
  const KhanBankBadge({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return PayrollBankBadge(bank: PayrollBanks.defaultOption, size: size);
  }
}
