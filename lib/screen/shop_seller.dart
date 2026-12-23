import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../color/color.dart';
import '../services/shop_service.dart';
import 'shop_seller_auth_dialog.dart';
import '../utils/api_error_message.dart';

class ShopSellerScreen extends StatefulWidget {
  const ShopSellerScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ShopSellerScreen> createState() => _ShopSellerScreenState();
}

class _ShopSellerScreenState extends State<ShopSellerScreen> {
  final _amountCtrl = TextEditingController();
  bool _submitting = false;
  Map<String, dynamic>? _qr;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final amount = num.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      _snack('Дүн оруулна уу');
      return;
    }
    final employeeCode = await showShopSellerAuthDialog(context);
    if (employeeCode == null || !mounted) return;

    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted) return;

    setState(() => _submitting = true);
    try {
      final row = await ShopService.createSellerQr(
        amount: amount,
        employeeCode: employeeCode,
      );
      if (!mounted) return;
      setState(() {
        _qr = row;
        _submitting = false;
      });
      return;
    } catch (e) {
      if (!mounted) return;
      _snack(resolveApiError(e));
    } finally {
      if (mounted && _qr == null) setState(() => _submitting = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: GoogleFonts.nunito(fontWeight: FontWeight.w700))),
    );
  }

  String _qrPayload(Map<String, dynamic> row) {
    final payload = row['qrPayload'] ?? row['qr_payload'];
    if (payload != null) return payload.toString();
    final token = row['qrToken'] ?? row['qr_token'] ?? '';
    return '{"type":"shop_purchase","token":"$token"}';
  }

  num _amountOf(Map<String, dynamic> row) {
    final raw = row['amount'];
    if (raw is num) return raw;
    return num.tryParse(raw?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    if (_qr != null) {
      return _qrView(_qr!);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Text(
          'Дүн оруулаад QR үүсгэнэ. Худалдан авагч уншуулна.',
          style: GoogleFonts.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.mutedText,
          ),
        ),
        const SizedBox(height: 14),
        Text('Дүн (₮)', style: AppTheme.labelStyle),
        const SizedBox(height: 8),
        TextFormField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          decoration: AppTheme.inputDecoration(hint: '15000'),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: _submitting ? null : _generate,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neon,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('QR үүсгэх', style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _qrView(Map<String, dynamic> row) {
    final amount = _amountOf(row);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Text(
          row['number']?.toString() ?? '',
          textAlign: TextAlign.center,
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${amount.toStringAsFixed(0)} ₮',
          textAlign: TextAlign.center,
          style: GoogleFonts.nunito(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppTheme.neon,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: _qrPayload(row),
              version: QrVersions.auto,
              size: 220,
            ),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () => setState(() => _qr = null),
          child: Text('Шинэ QR', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
