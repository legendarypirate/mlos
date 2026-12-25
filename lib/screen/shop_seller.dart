import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../color/color.dart';
import '../services/shop_service.dart';
import 'shop_seller_auth_dialog.dart';
import '../utils/api_error_message.dart';
import '../widgets/form_fields.dart';
import '../widgets/main_button.dart';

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

  void _snack(String msg) => showAppSnack(context, msg);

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
    AppTheme.watch(context);
    if (_qr != null) {
      return _qrView(_qr!);
    }

    return FormPageBody(
      button: MainButton(
        label: 'QR үүсгэх',
        icon: Icons.qr_code_2_rounded,
        loading: _submitting,
        onPressed: _submitting ? null : _generate,
      ),
      children: [
        Text(
          'Дүн оруулаад QR үүсгэнэ. Худалдан авагч уншуулна.',
          style: GoogleFonts.onest(
            fontSize: 15,
            height: 21 / 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
        LabeledField(
          label: 'Дүн (₮)',
          child: BigNumberField(
            controller: _amountCtrl,
            hint: '15000',
            unit: '₮',
          ),
        ),
      ],
    );
  }

  Widget _qrView(Map<String, dynamic> row) {
    final amount = _amountOf(row);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Text(
                row['number']?.toString() ?? '',
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${amount.toStringAsFixed(0)} ₮',
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 20),
              // QR: always black on white with a white margin (both modes).
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: QrImageView(
                    data: _qrPayload(row),
                    version: QrVersions.auto,
                    size: 240,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Colors.black,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        BottomActionBar(
          child: SecondaryButton(
            label: 'Шинэ QR',
            icon: Icons.refresh_rounded,
            onPressed: () => setState(() => _qr = null),
          ),
        ),
      ],
    );
  }
}
