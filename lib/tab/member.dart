import 'package:flutter/material.dart';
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
import '../widgets/notification_bell_button.dart';
import '../widgets/theme_mode_switch.dart';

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

  static const _primaryTeal = AppTheme.neon;
  static Color get _lightTeal => AppTheme.lightTeal;
  static Color get _darkText => AppTheme.darkText;
  static Color get _mutedText => AppTheme.mutedText;
  static Color get _borderColor => AppTheme.borderColor;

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
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
            content: Text(message, style: GoogleFonts.nunito()),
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return ColoredBox(
          color: AppTheme.screenBg,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Column(
                      children: [
                        _buildProfileSection(),
                        const SizedBox(height: 24),
                        _buildMenuCard(),
                        const SizedBox(height: 24),
                        _buildLogoutButton(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          const NotificationBellButton(),
          Expanded(
            child: Text(
              'ПРОФАЙЛ',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _primaryTeal,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: const ThemeModeAppBarSwitch(),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                userName.isNotEmpty ? userName : 'Хэрэглэгч',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                userPosition.isNotEmpty ? userPosition : 'Хэрэглэгч',
                style: GoogleFonts.nunito(fontSize: 14, color: _mutedText),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        _buildAvatarWithProgress(),
      ],
    );
  }

  Widget _buildAvatarWithProgress() {
    final progress = (anketPercent.clamp(0, 100)) / 100;
    final ringColor = anketPercent > 90 ? _primaryTeal : Colors.orange;
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 99,
            height: 99,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 7,
              backgroundColor: _borderColor,
              valueColor: AlwaysStoppedAnimation<Color>(ringColor),
            ),
          ),
          Container(
            width: 83,
            height: 83,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.cardBg, width: 3),
            ),
            child: ClipOval(
              child:
                  profileImageUrl != null && profileImageUrl!.isNotEmpty
                      ? Image.network(
                        profileImageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _profilePlaceholder(),
                      )
                      : _profilePlaceholder(),
            ),
          ),
          Positioned(
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ringColor.withValues(alpha: 0.4)),
              ),
              child: Text(
                '$anketPercent%',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: ringColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profilePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: _lightTeal,
      child: const Icon(Icons.person_outline, color: _primaryTeal, size: 36),
    );
  }

  Widget _buildMenuCard() {
    return Container(
      decoration: AppTheme.cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            _menuTile(Icons.person_outline, 'Хувийн мэдээлэл', () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
              if (updated == true) {
                await mobileSessionStore.refreshProfile(force: true);
              }
            }),
            if (!mobileSessionStore.isDriverRole) ...[
              Divider(height: 1, indent: 68, color: _borderColor),
              _menuTile(Icons.payments_outlined, 'Миний цалин', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EmployeeSalaryScreen(),
                  ),
                );
              }),
            ],
            Divider(height: 1, indent: 68, color: _borderColor),
            _menuTile(Icons.sticky_note_2_outlined, 'Тэмдэглэл', () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PersonalNotesScreen(),
                ),
              );
            }),
            Divider(height: 1, indent: 68, color: _borderColor),
            _menuTile(Icons.restaurant_menu_outlined, 'Хоол захиалах', () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MealOrderScreen(),
                ),
              );
            }),
            if (isKitchenMealBoardPhone(mobileSessionStore.userPhone)) ...[
              Divider(height: 1, indent: 68, color: _borderColor),
              _menuTile(Icons.receipt_long_outlined, 'Хоолны захиалга', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MealOrdersBoardScreen(),
                  ),
                );
              }),
            ],
            Divider(height: 1, indent: 68, color: _borderColor),
            _menuTile(Icons.star_rate_outlined, 'Үнэлгээ', () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PeerReviewScreen(),
                ),
              );
            }),
            Divider(height: 1, indent: 68, color: _borderColor),
            _menuTile(Icons.fact_check_outlined, 'Ирц бүртгэх', () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TeamAttendanceScreen(),
                ),
              );
            }),
            Divider(height: 1, indent: 68, color: _borderColor),
            _biometricTile(),
          ],
        ),
      ),
    );
  }

  Widget _biometricTile() {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _lightTeal,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(BiometricService.icon, color: _primaryTeal, size: 18),
      ),
      title: Text(
        BiometricService.loginLabel,
        style: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: _darkText,
        ),
      ),
      trailing: Switch(
        value: biometricEnabled,
        activeThumbColor: _primaryTeal,
        onChanged: (value) async {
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
        },
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _lightTeal,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: _primaryTeal, size: 18),
      ),
      title: Text(
        title,
        style: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: _darkText,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: Colors.grey.shade400,
        size: 22,
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.neon,
          foregroundColor: AppTheme.onNeon,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () async {
          final confirm = await showDialog<bool>(
            context: context,
            builder:
                (ctx) => AlertDialog(
                  title: Text(
                    'Гарах',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                  ),
                  content: Text(
                    'Та системээс гарах уу?',
                    style: GoogleFonts.nunito(),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Болих'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Гарах'),
                    ),
                  ],
                ),
          );
          if (confirm != true) return;
          await ApiClient.logout();
        },
        icon: Icon(Icons.logout_rounded, color: AppTheme.onNeon, size: 17),
        label: Text(
          'ГАРАХ',
          style: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: AppTheme.onNeon,
          ),
        ),
      ),
    );
  }
}
