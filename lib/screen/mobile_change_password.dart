import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:skyradio/color/color.dart';
import 'package:skyradio/home/home.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/biometric_service.dart';
import 'package:skyradio/services/mobile_session_store.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/top_alert.dart';

/// First mobile login — user must set their own password before using the app.
class MobileChangePasswordScreen extends StatefulWidget {
  const MobileChangePasswordScreen({super.key});

  @override
  State<MobileChangePasswordScreen> createState() =>
      _MobileChangePasswordScreenState();
}

class _MobileChangePasswordScreenState extends State<MobileChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _currentVisible = false;
  bool _newVisible = false;
  bool _confirmVisible = false;
  bool _submitting = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      await ApiClient.changeMobilePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;

      showTopAlert(
        context,
        'Нууц үг амжилттай солигдлоо',
        type: TopAlertType.success,
      );

      await mobileSessionStore.refreshProfile(force: true);
      await _maybePromptBiometricSetup();

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Home()),
      );
    } catch (e) {
      if (!mounted) return;
      showTopAlert(
        context,
        resolveApiError(e, action: 'Нууц үг солиход'),
        type: TopAlertType.error,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _maybePromptBiometricSetup() async {
    final hasPrompted = await BiometricService.hasPrompted();
    if (hasPrompted) return;

    final available = await BiometricService.isAvailable();
    await BiometricService.markPrompted();
    if (!available || !mounted) return;

    final enable = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              BiometricService.setupPromptTitle,
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
            content: Text(
              BiometricService.setupPromptMessage,
              style: GoogleFonts.nunito(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Үгүй'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Тийм'),
              ),
            ],
          ),
    );

    if (enable == true) {
      await BiometricService.setEnabled(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.screenBg,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: AppTheme.screenBg,
          elevation: 0,
          title: Text(
            'Нууц үг солих',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w800,
              color: dark ? Colors.white : AppTheme.darkText,
            ),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.neon.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.neon.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_reset, color: AppTheme.neon, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Админаас өгсөн түр нууц үгээ оруулаад шинэ нууц үгээ '
                          'тохируулна уу. Энэ алхмыг зөвхөн анхны апп нэвтрэлтээр '
                          'хийнэ.',
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            height: 1.45,
                            color: dark ? Colors.white70 : AppTheme.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildField(
                  label: 'ОДООГИЙН НУУЦ ҮГ',
                  controller: _currentController,
                  visible: _currentVisible,
                  onToggle: () => setState(() => _currentVisible = !_currentVisible),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Одоогийн нууц үг оруулна уу';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildField(
                  label: 'ШИНЭ НУУЦ ҮГ',
                  controller: _newController,
                  visible: _newVisible,
                  onToggle: () => setState(() => _newVisible = !_newVisible),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Шинэ нууц үг оруулна уу';
                    if (v.length < 8) return 'Дор хаяж 8 тэмдэгт байх ёстой';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildField(
                  label: 'ШИНЭ НУУЦ ҮГ БАТАЛГААЖУУЛАХ',
                  controller: _confirmController,
                  visible: _confirmVisible,
                  onToggle: () => setState(() => _confirmVisible = !_confirmVisible),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Нууц үгээ давтан оруулна уу';
                    if (v != _newController.text) return 'Нууц үг таарахгүй байна';
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: AppTheme.primaryButtonStyle,
                    child:
                        _submitting
                            ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.onNeon,
                              ),
                            )
                            : Text(
                              'Хадгалах',
                              style: GoogleFonts.nunito(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.onNeon,
                              ),
                            ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _submitting ? null : () => ApiClient.logout(),
                  child: Text(
                    'Гарах',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required bool visible,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
            color: AppTheme.mutedText,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: !visible,
          validator: validator,
          style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
          decoration: AppTheme.inputDecoration(
            hint: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF9E9E9E), size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: const Color(0xFF9E9E9E),
                size: 20,
              ),
              onPressed: onToggle,
            ),
          ),
        ),
      ],
    );
  }
}
