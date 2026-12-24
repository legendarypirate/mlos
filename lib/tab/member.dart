import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../screen/profile.dart';
import '../features/meal_order/meal_order.dart';
import '../features/personal_notes/personal_notes.dart';
import '../features/peer_review/peer_review.dart';
import '../features/team_attendance/team_attendance.dart';
import '../features/employee_salary/employee_salary.dart';
import '../services/api_client.dart';
import '../services/biometric_service.dart';
import '../services/device_settings_service.dart';
import '../services/mobile_session_store.dart';
import '../theme/theme_provider.dart';
import '../widgets/hero_header.dart';
import '../widgets/notification_bell_button.dart';

class Member extends StatefulWidget {
  final String username;
  const Member({super.key, required this.username});

  @override
  State<Member> createState() => _MemberState();
}

class _MemberState extends State<Member> {
  String userName = '';
  String userPosition = '';
  String? profileImageUrl;
  int anketPercent = 0;
  bool biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    mobileSessionStore.addListener(_handleSessionStoreChanged);
    _syncFromStore();
    mobileSessionStore.hydrateFromPrefs();
    mobileSessionStore.refreshProfile();
    _loadBiometricSetting();
  }

  @override
  void dispose() {
    mobileSessionStore.removeListener(_handleSessionStoreChanged);
    super.dispose();
  }

  void _handleSessionStoreChanged() {
    if (!mounted) return;
    setState(_syncFromStore);
  }

  void _syncFromStore() {
    userName = mobileSessionStore.userName;
    userPosition = mobileSessionStore.userPosition;
    profileImageUrl = mobileSessionStore.profileImageUrl;
    anketPercent = mobileSessionStore.anketPercent;
  }

  Future<void> _loadBiometricSetting() async {
    final enabled = await BiometricService.isEnabled();
    if (!mounted) return;
    setState(() => biometricEnabled = enabled);
  }

  Future<void> _showBiometricSettingsDialog(BiometricAvailability state) async {
    if (!mounted) return;
    final message = switch (state) {
      BiometricAvailability.noHardware =>
        'Энэ төхөөрөмж биометрик дэмжихгүй байна.',
      BiometricAvailability.noEnrollment =>
        BiometricService.noEnrollmentMessage,
      _ => 'Биометрик тохиргоог шалгана уу.',
    };

    await showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'Биометрик идэвхгүй байна',
              style: GoogleFonts.onest(fontWeight: FontWeight.w800),
            ),
            content: Text(message, style: GoogleFonts.onest()),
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
  }


  // Same rules as before: turning off needs nothing, turning on checks the
  // hardware and asks for a biometric confirmation.
  Future<void> _onBiometricChanged(bool value) async {
    if (!value) {
      await BiometricService.setEnabled(false);
      if (mounted) setState(() => biometricEnabled = false);
      return;
    }

    final availability = await BiometricService.getAvailability();
    if (availability != BiometricAvailability.available) {
      await _showBiometricSettingsDialog(availability);
      return;
    }

    final verified = await BiometricService.authenticate(
      reason: BiometricService.enablePromptReason,
    );
    if (!verified) return;

    await BiometricService.markPrompted();
    await BiometricService.setEnabled(true);
    if (mounted) setState(() => biometricEnabled = true);
  }

  Future<void> _confirmLogout() async {
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppTheme.card,
      barrierColor: const Color(0x9905140C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => const _LogoutSheet(),
    );
    if (confirm != true) return;
    await ApiClient.logout();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: heroOverlayStyle(),
          child: ColoredBox(
            color: AppTheme.screenBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHero(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                    children: [
                      _menuRow(Icons.person_outline, 'Хувийн мэдээлэл', () async {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProfileScreen(),
                          ),
                        );
                        if (updated == true) {
                          await mobileSessionStore.refreshProfile(force: true);
                        }
                      }),
                      if (!mobileSessionStore.isDriverRole)
                        _menuRow(Icons.payments_outlined, 'Миний цалин', () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const EmployeeSalaryScreen(),
                            ),
                          );
                        }),
                      _menuRow(Icons.sticky_note_2_outlined, 'Тэмдэглэл', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PersonalNotesScreen(),
                          ),
                        );
                      }),
                      _menuRow(Icons.restaurant_outlined, 'Хоол захиалах', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MealOrderScreen(),
                          ),
                        );
                      }),
                      if (isKitchenMealBoardPhone(mobileSessionStore.userPhone))
                        _menuRow(
                          Icons.receipt_long_outlined,
                          'Хоолны захиалга',
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => const MealOrdersBoardScreen(),
                              ),
                            );
                          },
                        ),
                      _menuRow(Icons.star_outline_rounded, 'Үнэлгээ', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PeerReviewScreen(),
                          ),
                        );
                      }),
                      _menuRow(Icons.checklist_rounded, 'Ирц бүртгэх', () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TeamAttendanceScreen(),
                          ),
                        );
                      }),
                      _switchRow(
                        icon: BiometricService.icon,
                        title: BiometricService.loginLabel,
                        value: biometricEnabled,
                        onChanged: _onBiometricChanged,
                      ),
                      _switchRow(
                        icon: Icons.dark_mode_outlined,
                        title: 'Харанхуй горим',
                        value: themeProvider.isDarkLooking,
                        onChanged: (_) => themeProvider.cycle(),
                      ),
                      _logoutRow(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHero() {
    final percent = anketPercent.clamp(0, 100);
    return HeroHeader(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: 'Анкет бөглөлт $percent%',
            image: true,
            child: SizedBox(
              width: 88,
              height: 88,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(88, 88),
                    painter: _CompletionRingPainter(percent / 100),
                  ),
                  HeroAvatar(
                    name: userName,
                    imageUrl: profileImageUrl,
                    size: 66,
                    fontSize: 23,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName.isNotEmpty ? userName : 'Хэрэглэгч',
                    style: GoogleFonts.onest(
                      fontSize: 24,
                      height: 30 / 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    userPosition.isNotEmpty ? userPosition : 'Хэрэглэгч',
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      height: 21 / 15,
                      color: AppTheme.heroMuted,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Анкет $anketPercent%',
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          const NotificationBellButton(onHero: true),
        ],
      ),
    );
  }

  BoxDecoration get _rowDivider => BoxDecoration(
    border: Border(bottom: BorderSide(color: AppTheme.line)),
  );

  Widget _rowLabel(String title, {Color? color, FontWeight? weight}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          title,
          style: GoogleFonts.onest(
            fontSize: 16,
            fontWeight: weight ?? FontWeight.w600,
            color: color ?? AppTheme.text,
          ),
        ),
      ),
    );
  }

  Widget _menuRow(IconData icon, String title, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          decoration: _rowDivider,
          child: Row(
            children: [
              Icon(icon, color: AppTheme.accent, size: 24),
              const SizedBox(width: 14),
              _rowLabel(title),
              Icon(Icons.chevron_right_rounded, color: AppTheme.muted, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(!value),
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            decoration: _rowDivider,
            child: Row(
              children: [
                Icon(icon, color: AppTheme.accent, size: 24),
                const SizedBox(width: 14),
                _rowLabel(title),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoutRow() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _confirmLogout,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Row(
            children: [
              Icon(Icons.logout_rounded, color: AppTheme.danger, size: 24),
              const SizedBox(width: 14),
              _rowLabel(
                'Гарах',
                color: AppTheme.danger,
                weight: FontWeight.w700,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logout confirmation: Болих closes, Гарах returns true.
class _LogoutSheet extends StatelessWidget {
  const _LogoutSheet();

  @override
  Widget build(BuildContext context) {
    final dangerFg =
        AppTheme.isDark ? AppTheme.screenBg : Colors.white;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Та системээс гарах уу?',
              style: GoogleFonts.onest(
                fontSize: 22,
                height: 28 / 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      foregroundColor: AppTheme.text,
                      backgroundColor: AppTheme.card,
                      side: BorderSide(
                        color: AppTheme.controlBorder,
                        width: 1.5,
                      ),
                      shape: shape,
                    ),
                    child: Text(
                      'Болих',
                      style: GoogleFonts.onest(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      backgroundColor: AppTheme.danger,
                      foregroundColor: dangerFg,
                      shape: shape,
                    ),
                    child: Text(
                      'Гарах',
                      style: GoogleFonts.onest(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Anket completion ring: heroDeep track, yellow progress from the top.
class _CompletionRingPainter extends CustomPainter {
  _CompletionRingPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Mockup: r = 38, stroke 6 in an 84 box, drawn at 88.
    final scale = size.width / 84;
    final center = size.center(Offset.zero);
    final radius = 38 * scale;
    final stroke = 6 * scale;
    final track =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = AppTheme.heroDeep;
    canvas.drawCircle(center, radius, track);
    final p = progress.clamp(0.0, 1.0).toDouble();
    if (p <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * p,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = AppTheme.action,
    );
  }

  @override
  bool shouldRepaint(covariant _CompletionRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
