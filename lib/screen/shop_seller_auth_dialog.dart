import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../widgets/employee_code_pin_field.dart';
import '../widgets/main_button.dart';

/// Returns employee code when confirmed, otherwise `null`.
Future<String?> showShopSellerAuthDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const _ShopSellerAuthDialog(),
  );
}

class _ShopSellerAuthDialog extends StatefulWidget {
  const _ShopSellerAuthDialog();

  @override
  State<_ShopSellerAuthDialog> createState() => _ShopSellerAuthDialogState();
}

class _ShopSellerAuthDialogState extends State<_ShopSellerAuthDialog> {
  static const _codeLength = 6;

  final _codeCtrl = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _closing = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    if (_closing) return;
    final code = _codeCtrl.text.trim();
    if (code.length != _codeLength) {
      setState(() => _error = 'Ажилтны код $_codeLength оронтой байна');
      return;
    }
    _closing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted) return;
    Navigator.of(context).pop(code);
  }

  void _cancel() {
    if (_closing) return;
    _closing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return AlertDialog(
      backgroundColor: AppTheme.card,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Худалдагчийн код',
        textAlign: TextAlign.center,
        style: GoogleFonts.onest(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: AppTheme.text,
        ),
      ),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width - 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Өөрийн 6 оронтой ажилтны кодоо оруулж бараа өгсөнөө бүртгүүлнэ.',
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppTheme.muted,
                height: 21 / 15,
              ),
            ),
            const SizedBox(height: 24),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: EmployeeCodePinField(
                length: _codeLength,
                boxSize: 44,
                gap: 8,
                controller: _codeCtrl,
                focusNode: _focus,
                autofocus: true,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onCompleted: (_) => _submit(),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.danger,
              ),
            ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: SecondaryButton(label: 'Болих', height: 48, onPressed: _cancel),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accentFill,
                    foregroundColor: AppTheme.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'QR үүсгэх',
                      style: GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
