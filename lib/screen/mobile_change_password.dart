import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:skyradio/color/color.dart';
import 'package:skyradio/home/home.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/biometric_service.dart';
import 'package:skyradio/services/mobile_session_store.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              BiometricService.setupPromptTitle,
              style: GoogleFonts.onest(fontWeight: FontWeight.w800),
            ),
            content: Text(
              BiometricService.setupPromptMessage,
              style: GoogleFonts.onest(),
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
    AppTheme.watch(context);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.screenBg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const ScreenHeader(
                title: 'Нууц үг солих',
                showBack: false,
                showBell: false,
              ),
              Expanded(
                child: FormPageBody(
                  formKey: _formKey,
                  button: MainButton(
                    label: 'Хадгалах',
                    loading: _submitting,
                    onPressed: _submitting ? null : _submit,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.tint,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lock_reset, color: AppTheme.accent, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Админаас өгсөн түр нууц үгээ оруулаад шинэ нууц үгээ '
                              'тохируулна уу. Энэ алхмыг зөвхөн анхны апп нэвтрэлтээр '
                              'хийнэ.',
                              style: GoogleFonts.onest(
                                fontSize: 15,
                                height: 22 / 15,
                                color: AppTheme.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildField(
                      label: 'Одоогийн нууц үг',
                      controller: _currentController,
                      visible: _currentVisible,
                      onToggle: () => setState(() => _currentVisible = !_currentVisible),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Одоогийн нууц үг оруулна уу';
                        return null;
                      },
                    ),
                    _buildField(
                      label: 'Шинэ нууц үг',
                      controller: _newController,
                      visible: _newVisible,
                      onToggle: () => setState(() => _newVisible = !_newVisible),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Шинэ нууц үг оруулна уу';
                        if (v.length < 8) return 'Дор хаяж 8 тэмдэгт байх ёстой';
                        return null;
                      },
                    ),
                    _buildField(
                      label: 'Шинэ нууц үг баталгаажуулах',
                      controller: _confirmController,
                      visible: _confirmVisible,
                      onToggle: () => setState(() => _confirmVisible = !_confirmVisible),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Нууц үгээ давтан оруулна уу';
                        if (v != _newController.text) return 'Нууц үг таарахгүй байна';
                        return null;
                      },
                    ),
                    Center(
                      child: TextButton(
                        onPressed: _submitting ? null : () => ApiClient.logout(),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(120, 48),
                          foregroundColor: AppTheme.muted,
                        ),
                        child: Text(
                          'Гарах',
                          style: GoogleFonts.onest(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
    return LabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        obscureText: !visible,
        validator: validator,
        style: appInputTextStyle,
        decoration: appInputDecoration(
          hint: '••••••••',
          prefixIcon: Icon(Icons.lock_outline, color: AppTheme.muted, size: 22),
          suffixIcon: IconButton(
            tooltip: visible ? 'Нуух' : 'Харуулах',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: AppTheme.muted,
              size: 22,
            ),
            onPressed: onToggle,
          ),
        ),
      ),
    );
  }
}
