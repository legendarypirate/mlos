import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../constants/payroll_banks.dart';

class PayrollBankBadge extends StatelessWidget {
  const PayrollBankBadge({super.key, required this.bank, this.size = 44});

  final PayrollBankOption bank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final badgeBg =
        bank.logoOnDarkBackground
            ? const Color(0xFF111114)
            : (AppTheme.isDark ? AppTheme.cardBg : const Color(0xFFFAFAF7));
    final badgeBorder =
        bank.logoOnDarkBackground
            ? const Color(0xFF2A2A30)
            : (AppTheme.isDark ? AppTheme.borderColor : const Color(0xFFE8E4DC));

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * (bank.logoOnDarkBackground ? 0.06 : 0.08)),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: badgeBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: AppTheme.isDark ? 0.24 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _buildLogo(size),
    );
  }

  Widget _buildLogo(double size) {
    final asset = bank.logoAsset;
    if (asset == null) return _fallbackLabel(size);

    if (asset.endsWith('.svg')) {
      return SvgPicture.asset(
        asset,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => _fallbackLabel(size),
      );
    }

    return Image.asset(
      asset,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => _fallbackLabel(size),
    );
  }

  Widget _fallbackLabel(double size) {
    return Center(
      child: Text(
        bank.shortLabel,
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(
          fontSize: size * 0.22,
          fontWeight: FontWeight.w800,
          color: bank.brandColor,
          height: 1,
        ),
      ),
    );
  }
}

String formatBankAccountDisplay(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 10) return raw;
  return '${digits.substring(0, 4)} ${digits.substring(4, 7)} ${digits.substring(7)}';
}
