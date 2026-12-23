import 'package:flutter/material.dart';

class PayrollBankOption {
  const PayrollBankOption({
    required this.name,
    required this.shortLabel,
    required this.brandColor,
    this.logoAsset,
    this.logoOnDarkBackground = false,
  });

  /// Stored in API / DB as `bankName`.
  final String name;
  final String shortLabel;
  final Color brandColor;
  final String? logoAsset;
  final bool logoOnDarkBackground;
}

class PayrollBanks {
  PayrollBanks._();

  static const defaultBankName = 'Хаан банк';

  static const options = <PayrollBankOption>[
    PayrollBankOption(
      name: 'Хаан банк',
      shortLabel: 'Khan',
      brandColor: Color(0xFF00843D),
      logoAsset: 'assets/logo_khan.png',
    ),
    PayrollBankOption(
      name: 'Хас банк',
      shortLabel: 'Xac',
      brandColor: Color(0xFF007A5E),
      logoAsset: 'assets/logo_xac.png',
    ),
    PayrollBankOption(
      name: 'М банк',
      shortLabel: 'M',
      brandColor: Color(0xFFE31837),
      logoAsset: 'assets/logo_mbank.png',
      logoOnDarkBackground: true,
    ),
    PayrollBankOption(
      name: 'Голомт банк',
      shortLabel: 'Golomt',
      brandColor: Color(0xFF0054A6),
      logoAsset: 'assets/logo_golomt.png',
      logoOnDarkBackground: true,
    ),
    PayrollBankOption(
      name: 'Худалдаа хөгжлийн банк',
      shortLabel: 'TDB',
      brandColor: Color(0xFF003B71),
      logoAsset: 'assets/logo_tdb.png',
      logoOnDarkBackground: true,
    ),
  ];

  static PayrollBankOption get defaultOption => options.first;

  static PayrollBankOption resolve(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return defaultOption;
    return options.firstWhere(
      (bank) => bank.name == trimmed,
      orElse: () => defaultOption,
    );
  }

  static bool isAllowedName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    return options.any((bank) => bank.name == trimmed);
  }
}
