import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skyradio/home/home.dart';
import 'package:skyradio/screen/force_update.dart';
import 'package:skyradio/screen/mobile_change_password.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/services/location_service.dart';
import 'package:skyradio/services/device_service.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/biometric_service.dart';
import 'package:skyradio/services/device_settings_service.dart';
import 'package:skyradio/services/mobile_session_store.dart';
import 'package:skyradio/theme/theme_provider.dart';
import 'package:skyradio/widgets/top_alert.dart';

class Login extends StatefulWidget {
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  static const _rememberMeKey = 'remember_me';
  static const _savedPhoneKey = 'saved_phone';

  bool _passwordVisible = false;
  bool _isAuthenticating = false;
  bool _rememberMe = true;
  bool _biometricEnabled = false;
  String _appVersion = '';

  TextEditingController phoneController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  static const _primaryTeal = AppTheme.neon;
  static Color get _lightTeal => AppTheme.lightTeal;
  static Color get _labelColor => AppTheme.mutedText;
  static Color get _darkText => AppTheme.darkText;
  static Color get _mutedText => AppTheme.mutedText;
  static Color get _borderColor => AppTheme.borderColor;
  static Color get _inputBg =>
      AppTheme.isDark ? AppTheme.darkBg : const Color(0xFFF7FAF9);

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _appVersion = info.version);
    } catch (_) {
      // Keep login usable if native version lookup fails.
    }
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? true;
    final savedPhone = prefs.getString(_savedPhoneKey) ?? '';
    final biometricEnabled = await BiometricService.isEnabled();

    if (!mounted) return;
    setState(() {
      _rememberMe = rememberMe;
      _biometricEnabled = biometricEnabled;
      if (rememberMe && savedPhone.isNotEmpty) {
        phoneController.text = savedPhone;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        final size = MediaQuery.sizeOf(context);
        final dark = AppTheme.isDark;
        final titleColor = dark ? Colors.white : AppTheme.darkText;
        final subtitleColor =
            dark ? Colors.white.withValues(alpha: 0.75) : AppTheme.mutedText;

        return Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: AppTheme.screenBg,
          body: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors:
                          dark
                              ? const [
                                Color(0xFF071512),
                                Color(0xFF0C2420),
                                Color(0xFF1C1C1E),
                              ]
                              : const [
                                Color(0xFFE8F5F1),
                                Color(0xFFF3F7F6),
                                Color(0xFFFFFFFF),
                              ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -size.height * 0.08,
                right: -size.width * 0.2,
                child: Container(
                  width: size.width * 0.7,
                  height: size.width * 0.7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.neon.withValues(alpha: dark ? 0.28 : 0.18),
                        AppTheme.neon.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: size.height * 0.12,
                left: -size.width * 0.25,
                child: Container(
                  width: size.width * 0.55,
                  height: size.width * 0.55,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.neonDark.withValues(alpha: dark ? 0.22 : 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: themeProvider.label,
                            onPressed: () => themeProvider.cycle(),
                            icon: Icon(
                              themeProvider.icon,
                              color: dark ? Colors.white70 : AppTheme.mutedText,
                            ),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                const SizedBox(height: 8),
                                _buildLogoSection(titleColor, subtitleColor),
                                const SizedBox(height: 28),
                                _buildLoginCard(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildLanguageSelector(dark),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogoSection(Color titleColor, Color subtitleColor) {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color:
                  AppTheme.isDark
                      ? Colors.white.withValues(alpha: 0.22)
                      : AppTheme.borderColor,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.neon.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset('assets/hbt.jpg', fit: BoxFit.cover),
        ),
        const SizedBox(height: 16),
        Text(
          'ХБТ',
          style: GoogleFonts.nunito(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Байгууллагын нэгдсэн ирцийн систем',
          style: GoogleFonts.nunito(fontSize: 13, color: subtitleColor),
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPhoneField(),
          const SizedBox(height: 14),
          _buildPasswordField(),
          const SizedBox(height: 12),
          _buildRememberMeRow(),
          const SizedBox(height: 16),
          _buildLoginButton(),
          if (_appVersion.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'v$_appVersion',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _labelColor,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: Divider(color: AppTheme.borderColor, height: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'ХУРДАН НЭВТРЭХ',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: _labelColor,
                  ),
                ),
              ),
              Expanded(child: Divider(color: AppTheme.borderColor, height: 1)),
            ],
          ),
          const SizedBox(height: 16),
          Center(child: _buildBiometricButton()),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: _labelColor,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return AppTheme.inputDecoration(
      hint: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('УТАСНЫ ДУГААР'),
        const SizedBox(height: 8),
        TextFormField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          style: GoogleFonts.nunito(fontSize: 15, color: _darkText),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Утасны дугаар оруулна уу';
            }
            return null;
          },
          decoration: _inputDecoration(
            hint: 'Жишээ: 99119911',
            prefixIcon: const Icon(
              Icons.person_outline,
              color: Color(0xFF9E9E9E),
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildLabel('НУУЦ ҮГ'),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Нууц үг мартсан?',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _primaryTeal,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: passwordController,
          obscureText: !_passwordVisible,
          style: GoogleFonts.nunito(fontSize: 15, color: _darkText),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Нууц үг оруулна уу';
            }
            return null;
          },
          decoration: _inputDecoration(
            hint: '••••••••',
            prefixIcon: const Icon(
              Icons.lock_outline,
              color: Color(0xFF9E9E9E),
              size: 20,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _passwordVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF9E9E9E),
                size: 20,
              ),
              onPressed: () {
                setState(() => _passwordVisible = !_passwordVisible);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRememberMeRow() {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _rememberMe,
            onChanged:
                _isAuthenticating
                    ? null
                    : (value) => setState(() => _rememberMe = value ?? false),
            activeColor: _primaryTeal,
            side: BorderSide(color: _borderColor),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap:
              _isAuthenticating
                  ? null
                  : () => setState(() => _rememberMe = !_rememberMe),
          child: Text(
            'Намайг сана',
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _darkText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      height: 44,
      child: FilledButton(
        onPressed: _isAuthenticating ? null : _handleLogin,
        style: AppTheme.primaryButtonStyle,
        child:
            _isAuthenticating
                ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.onNeon,
                  ),
                )
                : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Нэвтрэх',
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.onNeon,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 18, color: AppTheme.onNeon),
                  ],
                ),
      ),
    );
  }

  Widget _buildBiometricButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isAuthenticating ? null : _handleBiometricLogin,
        borderRadius: BorderRadius.circular(32),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppTheme.neon.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.neon.withValues(alpha: 0.35)),
          ),
          child: Icon(BiometricService.icon, color: AppTheme.neon, size: 28),
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(bool dark) {
    final color =
        dark ? Colors.white.withValues(alpha: 0.5) : AppTheme.mutedText;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.language, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          'Монгол хэл (MN)',
          style: GoogleFonts.nunito(fontSize: 12, color: color),
        ),
      ],
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isAuthenticating = true);

    try {
      final device = await DeviceService.getDevicePayload();
      final phone = _normalizePhone(phoneController.text);
      final password = passwordController.text.trim();
      final url = Uri.parse('${Url.url}/api/v1/auth/mobile_login');
      final response = await http.post(
        url,
        headers: Url.headers(
          json: true,
          deviceId: device['device_id']?.toString(),
        ),
        body: jsonEncode({
          'phone': phone,
          'password': password,
          'deviceId': device['device_id'],
          'deviceName': device['device_name'],
          'platform': device['platform'],
          'model': device['model'],
        }),
      );

      if (!mounted) return;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid response');
      }
      final data = unwrapApiPayload(decoded);

      final ok =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['token'] != null;
      if (ok) {
        final user = data['user'] as Map<String, dynamic>? ?? {};
        final userId =
            user['id'] is num
                ? (user['id'] as num).toInt()
                : int.parse('${user['id']}');
        final deviceInfo = data['device'] as Map<String, dynamic>?;
        final permissions =
            (user['permissions'] as List?)?.map((e) => e.toString()).toList() ??
            const <String>[];

        final deviceStatus = deviceInfo?['status']?.toString();
        final canAccess = deviceInfo?['can_access'] == true;
        final mustChangePassword = ApiClient.readMustChangePasswordFlag(
          data,
          user: user,
        );

        await ApiClient.saveSession(
          userId: userId,
          token: data['token'].toString(),
          deviceId:
              (deviceInfo?['device_id'] ?? device['device_id']).toString(),
          userName: (user['username'] ?? '').toString(),
          userPhone: (user['phone'] ?? '').toString(),
          deviceStatus: deviceStatus ?? (canAccess ? 'approved' : 'pending'),
          deviceCanAccess: canAccess,
          expiresInSeconds:
              data['expiresIn'] is num
                  ? (data['expiresIn'] as num).toInt()
                  : null,
          permissions: permissions,
          roleName: user['role']?.toString(),
          mustChangePasswordRequired: mustChangePassword,
        );
        await mobileSessionStore.hydrateFromPrefs();

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_rememberMeKey, _rememberMe);
        if (_rememberMe) {
          await prefs.setString(_savedPhoneKey, phone);
        } else {
          await prefs.remove(_savedPhoneKey);
        }

        if (!mounted) return;
        if (await ForceUpdateScreen.blockIfRequired(context)) return;

        if (mustChangePassword) {
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MobileChangePasswordScreen()),
          );
          return;
        }

        await LocationService.requestPermission();
        await _maybePromptBiometricSetup();
        await mobileSessionStore.refreshProfile(force: true);
        // Do not call /devices/mobile/me while pending — it used to inherit
        // another device's approval and clear the warning banner.
        if (canAccess) {
          await mobileSessionStore.refreshDeviceStatus(force: true);
        } else {
          await mobileSessionStore.hydrateFromPrefs();
        }
        if (!mounted) return;

        final pendingMessage = ApiClient.resolveDeviceMessage(deviceInfo);

        if (!canAccess) {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(Icons.phonelink_lock, color: AppTheme.neon, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Төхөөрөмж баталгаажуулах',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Text(
                pendingMessage,
                style: GoogleFonts.nunito(fontSize: 14, height: 1.45),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Ойлголоо',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: AppTheme.neon),
                  ),
                ),
              ],
            ),
          );
        } else {
          showTopAlert(
            context,
            'Амжилттай нэвтэрлээ',
            type: TopAlertType.success,
          );
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => Home()),
        );
      } else {
        final message =
            decoded['message']?.toString() ??
            data['message']?.toString() ??
            'Нэвтрэх амжилтгүй (HTTP ${response.statusCode})';
        showError(message);
      }
    } catch (e) {
      if (mounted) showError('Алдаа: $e');
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  void showError(String message) {
    showTopAlert(context, message, type: TopAlertType.error);
  }

  String _normalizePhone(String value) {
    var phone = value.trim().replaceAll(RegExp(r'\s+'), '');
    if (phone.startsWith('+976')) {
      phone = phone.substring(4);
    } else if (phone.startsWith('976') && phone.length > 8) {
      phone = phone.substring(3);
    }
    return phone;
  }

  Future<void> _handleBiometricLogin() async {
    final hasSession = await ApiClient.hasValidSession();
    if (!hasSession) {
      if (!mounted) return;
      showError(BiometricService.sessionRequiredMessage);
      return;
    }

    if (!_biometricEnabled) {
      final availability = await BiometricService.getAvailability();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(
                BiometricService.disabledDialogTitle,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
              ),
              content: Text(
                availability == BiometricAvailability.noEnrollment
                    ? BiometricService.noEnrollmentMessage
                    : BiometricService.disabledDialogMessage,
                style: GoogleFonts.nunito(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Хаах'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await DeviceSettingsService.openBiometricSettings();
                  },
                  child: const Text('Тохиргоо нээх'),
                ),
              ],
            ),
      );
      return;
    }

    final availability = await BiometricService.getAvailability();
    if (availability != BiometricAvailability.available) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(
                BiometricService.unavailableDialogTitle,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
              ),
              content: Text(
                BiometricService.unavailableMessage,
                style: GoogleFonts.nunito(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Хаах'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await DeviceSettingsService.openBiometricSettings();
                  },
                  child: const Text('Тохиргоо нээх'),
                ),
              ],
            ),
      );
      return;
    }

    setState(() => _isAuthenticating = true);
    try {
      final ok = await BiometricService.authenticate();
      if (!mounted) return;
      if (!ok) {
        showError('Биометрик баталгаажуулалт амжилтгүй боллоо');
        return;
      }

      await ApiClient.refreshDeviceStatus();
      if (!mounted) return;
      if (await ForceUpdateScreen.blockIfRequired(context)) return;

      if (await ApiClient.mustChangePasswordRequired()) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MobileChangePasswordScreen()),
        );
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => Home()),
      );
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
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
      if (mounted) {
        setState(() => _biometricEnabled = true);
      }
    }
  }
}
