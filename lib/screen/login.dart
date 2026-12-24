import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  // Sizes from design/html/1-login.html (390 x 844 mockup).
  static const double _heroHeight = 282;
  static const double _logoTop = 30;
  static const double _logoWidth = 182;
  static const double _logoHeight = 189;
  static const double _sheetOverlap = 30;
  static const double _sheetRadius = 28;
  static const double _fieldRadius = 14;
  static const double _buttonHeight = 56;
  static const double _buttonRadius = 16;
  static const double _minTouch = 48;

  bool _passwordVisible = false;
  bool _isAuthenticating = false;
  bool _rememberMe = true;
  bool _biometricEnabled = false;
  String _appVersion = '';

  TextEditingController phoneController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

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
        final dark = AppTheme.isDark;
        // In dark mode the sheet uses screenBg (spec §1).
        final sheetBg = AppTheme.screenBg;
        final insets = MediaQuery.paddingOf(context);
        final heroHeight = _heroHeight + insets.top;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          // Light status bar icons on the brand-colour hero, in both modes.
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: sheetBg,
            systemNavigationBarIconBrightness:
                dark ? Brightness.light : Brightness.dark,
          ),
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            backgroundColor: sheetBg,
            body: Form(
              key: _formKey,
              child: CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: heroHeight,
                          child: _buildHero(insets.top),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(height: heroHeight - _sheetOverlap),
                            Expanded(
                              child: _buildSheet(sheetBg, insets.bottom),
                            ),
                          ],
                        ),
                        Positioned(
                          top: insets.top + 4,
                          right: 8,
                          child: _buildThemeToggle(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHero(double topInset) {
    return ColoredBox(
      color: AppTheme.hero,
      child: Padding(
        padding: EdgeInsets.only(top: topInset + _logoTop),
        child: Align(
          alignment: Alignment.topCenter,
          child: Image.asset(
            'assets/hbt_white.png',
            width: _logoWidth,
            height: _logoHeight,
            fit: BoxFit.contain,
            semanticLabel: 'ХБТ, Хонгор Бээс Транс',
          ),
        ),
      ),
    );
  }

  Widget _buildThemeToggle() {
    return IconButton(
      tooltip: themeProvider.label,
      onPressed: () => themeProvider.cycle(),
      constraints: const BoxConstraints.tightFor(
        width: _minTouch,
        height: _minTouch,
      ),
      padding: EdgeInsets.zero,
      icon: Icon(themeProvider.icon, color: Colors.white, size: 24),
    );
  }

  Widget _buildSheet(Color background, double bottomInset) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 18 + bottomInset),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(_sheetRadius),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Нэвтрэх',
            style: GoogleFonts.onest(
              fontSize: 28,
              height: 34 / 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Байгууллагын нэгдсэн ирцийн систем',
            style: GoogleFonts.onest(
              fontSize: 15,
              height: 22 / 15,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 18),
          _buildPhoneField(),
          const SizedBox(height: 2),
          _buildPasswordField(),
          _buildRememberMeRow(),
          const SizedBox(height: 10),
          _buildLoginButton(),
          const SizedBox(height: 10),
          _buildBiometricButton(),
          const SizedBox(height: 16),
          const Spacer(),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.onest(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.text,
      ),
    );
  }

  TextStyle get _fieldTextStyle => GoogleFonts.onest(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppTheme.text,
      );

  TextStyle get _errorStyle => GoogleFonts.onest(
        fontSize: 13,
        height: 17 / 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.danger,
      );

  InputDecoration _fieldDecoration({required String hint, Widget? suffixIcon}) {
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.onest(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: AppTheme.muted,
      ),
      filled: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(
        minWidth: _minTouch + 4,
        minHeight: _minTouch,
      ),
      // Reserve the error line so the form does not jump when a
      // validator message appears below the field.
      helperText: ' ',
      helperStyle: _errorStyle,
      errorStyle: _errorStyle,
      errorMaxLines: 2,
      border: border(AppTheme.controlBorder),
      enabledBorder: border(AppTheme.controlBorder),
      focusedBorder: border(AppTheme.accent, 2),
      errorBorder: border(AppTheme.danger),
      focusedErrorBorder: border(AppTheme.danger, 2),
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Утасны дугаар'),
        const SizedBox(height: 6),
        TextFormField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          style: _fieldTextStyle,
          cursorColor: AppTheme.accent,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Утасны дугаар оруулна уу';
            }
            return null;
          },
          decoration: _fieldDecoration(hint: 'Жишээ: 99119911'),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Нууц үг'),
        const SizedBox(height: 6),
        TextFormField(
          controller: passwordController,
          obscureText: !_passwordVisible,
          style: _fieldTextStyle,
          cursorColor: AppTheme.accent,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Нууц үг оруулна уу';
            }
            return null;
          },
          decoration: _fieldDecoration(
            hint: 'Нууц үгээ оруулна уу',
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                tooltip: _passwordVisible ? 'Нууц үг нуух' : 'Нууц үг харах',
                constraints: const BoxConstraints.tightFor(
                  width: _minTouch,
                  height: _minTouch,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(
                  _passwordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppTheme.muted,
                  size: 24,
                ),
                onPressed: () {
                  setState(() => _passwordVisible = !_passwordVisible);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRememberMeRow() {
    final enabled = !_isAuthenticating;
    return Row(
      children: [
        Flexible(
          child: InkWell(
            onTap:
                enabled ? () => setState(() => _rememberMe = !_rememberMe) : null,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minTouch),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _rememberMe,
                      onChanged:
                          enabled
                              ? (value) =>
                                  setState(() => _rememberMe = value ?? false)
                              : null,
                      activeColor: AppTheme.accent,
                      checkColor: AppTheme.onAccent,
                      side: BorderSide(
                        color: AppTheme.controlBorder,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Намайг сана',
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              // Does nothing today (kept as-is, see SPEC §1).
              onPressed: () {},
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.accent,
                minimumSize: const Size(_minTouch, _minTouch),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Нууц үг мартсан?',
                textAlign: TextAlign.end,
                style: GoogleFonts.onest(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.accent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _buttonHeight),
      child: FilledButton(
        onPressed: _isAuthenticating ? null : _handleLogin,
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.accent,
          foregroundColor: AppTheme.onAccent,
          disabledBackgroundColor: AppTheme.accent,
          disabledForegroundColor: AppTheme.onAccent,
          elevation: 0,
          minimumSize: const Size.fromHeight(_buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
        ),
        child:
            _isAuthenticating
                ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppTheme.onAccent,
                  ),
                )
                : Text(
                  'Нэвтрэх',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.onest(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onAccent,
                  ),
                ),
      ),
    );
  }

  Widget _buildBiometricButton() {
    return OutlinedButton.icon(
      onPressed: _isAuthenticating ? null : _handleBiometricLogin,
      icon: Icon(BiometricService.icon, size: 24),
      label: Text(
        BiometricService.loginLabel,
        textAlign: TextAlign.center,
        style: GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.accent,
        minimumSize: const Size.fromHeight(_buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        side: BorderSide(color: AppTheme.accent, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    final style = GoogleFonts.onest(
      fontSize: 13,
      height: 18 / 13,
      color: AppTheme.muted,
    );
    return Row(
      children: [
        Icon(Icons.language, size: 18, color: AppTheme.muted),
        const SizedBox(width: 7),
        Expanded(child: Text('Монгол хэл (MN)', style: style)),
        if (_appVersion.isNotEmpty) Text('v$_appVersion', style: style),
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
                      style: GoogleFonts.onest(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Text(
                pendingMessage,
                style: GoogleFonts.onest(fontSize: 14, height: 1.45),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Ойлголоо',
                    style: GoogleFonts.onest(fontWeight: FontWeight.w800, color: AppTheme.neon),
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
                style: GoogleFonts.onest(fontWeight: FontWeight.w800),
              ),
              content: Text(
                availability == BiometricAvailability.noEnrollment
                    ? BiometricService.noEnrollmentMessage
                    : BiometricService.disabledDialogMessage,
                style: GoogleFonts.onest(),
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
                style: GoogleFonts.onest(fontWeight: FontWeight.w800),
              ),
              content: Text(
                BiometricService.unavailableMessage,
                style: GoogleFonts.onest(),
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
      if (mounted) {
        setState(() => _biometricEnabled = true);
      }
    }
  }
}
