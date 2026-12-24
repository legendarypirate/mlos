import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

import '../assist/assist_map_screen.dart';
import '../color/color.dart';
import '../features/attendance_correction/attendance_correction.dart';
import '../features/attendance_history/attendance_history.dart';
import '../features/leave_request/leave_request.dart';
import '../inspection/screens/inspection_hub_screen.dart';
import '../services/api_client.dart';
import '../services/device_settings_service.dart';
import '../services/location_service.dart';
import '../services/mobile_session_store.dart';
import '../widgets/notification_bell_button.dart';
import '../widgets/top_alert.dart';

class HomeScreen extends StatefulWidget {
  final String username;

  const HomeScreen({super.key, required this.username});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int? userId;
  String? checkInTime;
  String? checkOutTime;
  bool attendanceLoading = false;
  String? attendanceAction;
  List<AttendanceHistoryItem> _recentHistory = const [];
  final AttendanceHistoryRepository _historyRepo =
      const AttendanceHistoryRepository();
  Timer? _deviceStatusTimer;
  bool _canAssistCall = false;
  bool _deviceStatusLoading = false;

  static Color get _primaryTeal => AppTheme.neon;
  static Color get _darkText => AppTheme.darkText;
  static Color get _mutedText => AppTheme.mutedText;
  static Color get _lightGrey => AppTheme.cardBg;
  static const _lightBlue = Color(0xFF0D3D32);
  static Color get _lightBlueAccent => AppTheme.neon;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    mobileSessionStore.addListener(_handleSessionStoreChanged);
    mobileSessionStore.hydrateFromPrefs();
    mobileSessionStore.refreshProfile();
    mobileSessionStore.refreshDeviceStatus().then((_) {
      if (!mounted) return;
      if (!deviceCanAccess) {
        _loadDeviceStatus(notifyOnApproval: true);
      }
    });
    _loadAttendance();
    _loadRecentHistory();
    _loadAssistPermission();
  }

  Future<void> refreshProfileState() async {
    await mobileSessionStore.refreshProfile(force: true);
  }

  String? get profileImageUrl => mobileSessionStore.profileImageUrl;
  bool get deviceCanAccess => mobileSessionStore.deviceCanAccess;
  String? get deviceMessage => mobileSessionStore.deviceMessage;
  int get anketPercent => mobileSessionStore.anketPercent;
  bool get canUseAttendance => mobileSessionStore.canUseAttendance;
  bool get canTapAttendance => mobileSessionStore.canTapAttendance;
  bool get hasValidBankAccount => mobileSessionStore.hasValidBankAccount;

  void _handleSessionStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadAssistPermission() async {
    final ok = await ApiClient.hasPermission('assist.call:create') ||
        await ApiClient.hasPermission('sos.call');
    if (mounted) setState(() => _canAssistCall = ok);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadDeviceStatus(notifyOnApproval: true);
      mobileSessionStore.refreshProfile(force: true);
      _loadAttendance();
      _loadRecentHistory();
    }
  }

  void _startDeviceStatusPolling() {
    _deviceStatusTimer?.cancel();
    if (deviceCanAccess) return;

    _deviceStatusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || deviceCanAccess) {
        _deviceStatusTimer?.cancel();
        return;
      }
      _loadDeviceStatus(notifyOnApproval: true);
    });
  }

  Future<void> _loadDeviceStatus({bool notifyOnApproval = false}) async {
    if (_deviceStatusLoading) return;
    _deviceStatusLoading = true;
    try {
      final wasApproved = deviceCanAccess;
      await mobileSessionStore.refreshDeviceStatus(force: true);
      if (!mounted) return;

      if (deviceCanAccess) {
        _deviceStatusTimer?.cancel();
        if (!wasApproved && notifyOnApproval) {
          showTopAlert(
            context,
            'Төхөөрөмж баталгаажлаа. Ирц бүртгэх боломжтой',
            type: TopAlertType.success,
          );
        }
      } else {
        _startDeviceStatusPolling();
      }
    } finally {
      _deviceStatusLoading = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    mobileSessionStore.removeListener(_handleSessionStoreChanged);
    _deviceStatusTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('user_id');
    if (id == null) return;
    if (userId != id) {
      setState(() => userId = id);
    }
    try {
      final response = await ApiClient.get('/api/v1/attendances/mobile/today');
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final data = unwrapApiPayload(decoded);
          final nextIn =
              data['id'] != null ? data['checkInAt']?.toString() : null;
          final nextOut =
              data['id'] != null ? data['checkOutAt']?.toString() : null;
          if (!mounted) return;
          if (nextIn != checkInTime || nextOut != checkOutTime) {
            setState(() {
              checkInTime = nextIn;
              checkOutTime = nextOut;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Attendance load error: $e');
    }
  }

  Future<void> _loadRecentHistory() async {
    try {
      final items = await _historyRepo.fetchRecent();
      if (!mounted) return;
      setState(() => _recentHistory = items);
    } catch (e) {
      debugPrint('Attendance history load error: $e');
    }
  }

  Future<void> _openFullHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AttendanceHistoryScreen()),
    );
    if (mounted) await _loadRecentHistory();
  }

  String _formatTime(String? iso, {String empty = '--:--'}) {
    if (iso == null) return empty;
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return empty;
    }
  }

  bool get _isWorking => checkInTime != null && checkOutTime == null;

  Future<Map<String, double>?> _getLocationCoords() async {
    try {
      final location = await LocationService.getCurrentPosition();
      return {'latitude': location.latitude, 'longitude': location.longitude};
    } on LocationException catch (e) {
      if (!mounted) return null;
      await _showLocationIssueDialog(e);
      return null;
    } catch (e) {
      if (mounted) {
        showTopAlert(context, '$e', type: TopAlertType.error);
      }
      return null;
    }
  }

  Future<void> _showLocationIssueDialog(LocationException error) async {
    final openActionLabel =
        error.issue == LocationIssue.serviceDisabled
            ? 'GPS тохиргоо нээх'
            : 'App permissions нээх';

    await showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'Байршлын тохиргоо шаардлагатай',
              style: GoogleFonts.onest(fontWeight: FontWeight.w800),
            ),
            content: Text(error.message, style: GoogleFonts.onest()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Хаах'),
              ),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  if (error.issue == LocationIssue.serviceDisabled) {
                    await DeviceSettingsService.openLocationSettings();
                  } else {
                    await DeviceSettingsService.openAppSettings();
                  }
                },
                child: Text(openActionLabel),
              ),
            ],
          ),
    );
  }

  Future<void> _checkIn() async {
    if (userId == null || attendanceLoading) return;
    if (!canUseAttendance) {
      showTopAlert(
        context,
        'Анкет бөглөлт $anketPercent%. Ирц бүртгэхийн тулд 90%-аас дээш бөглөнө үү.',
        type: TopAlertType.warning,
      );
      return;
    }
    if (!hasValidBankAccount) {
      showTopAlert(
        context,
        'Цалин авах 10 оронтой банкны дансаа профайл дээр бөглөнө үү.',
        type: TopAlertType.warning,
      );
      return;
    }
    await _loadDeviceStatus();
    if (!deviceCanAccess) {
      showTopAlert(
        context,
        deviceMessage ?? 'Төхөөрөмж баталгаажаагүй байна',
        type: TopAlertType.warning,
      );
      return;
    }
    setState(() {
      attendanceLoading = true;
      attendanceAction = 'checkIn';
    });
    try {
      final coords = await _getLocationCoords();
      if (coords == null) return;

      final response = await ApiClient.post(
        '/api/v1/attendances/mobile/check-in',
        body: {
          'latitude': coords['latitude']?.toString(),
          'longitude': coords['longitude']?.toString(),
        },
      );
      if (!mounted) return;
      final json = jsonDecode(response.body);
      final ok =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          json is Map<String, dynamic> &&
          json['success'] == true;
      if (ok) {
        showTopAlert(
          context,
          'Ирсэн цаг амжилттай бүртгэгдлээ',
          type: TopAlertType.success,
        );
        await _loadAttendance();
        await _loadRecentHistory();
      } else {
        showTopAlert(
          context,
          json is Map
              ? (json['message']?.toString() ?? 'Алдаа гарлаа')
              : 'Алдаа гарлаа',
          type: TopAlertType.error,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showTopAlert(context, 'Алдаа: $e', type: TopAlertType.error);
    } finally {
      if (mounted) {
        setState(() {
          attendanceLoading = false;
          attendanceAction = null;
        });
      }
    }
  }

  Future<void> _checkOut() async {
    if (userId == null || attendanceLoading) return;
    if (!canUseAttendance) {
      showTopAlert(
        context,
        'Анкет бөглөлт $anketPercent%. Ирц бүртгэхийн тулд 90%-аас дээш бөглөнө үү.',
        type: TopAlertType.warning,
      );
      return;
    }
    if (!hasValidBankAccount) {
      showTopAlert(
        context,
        'Цалин авах 10 оронтой банкны дансаа профайл дээр бөглөнө үү.',
        type: TopAlertType.warning,
      );
      return;
    }
    await _loadDeviceStatus();
    if (!deviceCanAccess) {
      showTopAlert(
        context,
        deviceMessage ?? 'Төхөөрөмж баталгаажаагүй байна',
        type: TopAlertType.warning,
      );
      return;
    }
    setState(() {
      attendanceLoading = true;
      attendanceAction = 'checkOut';
    });
    try {
      final coords = await _getLocationCoords();
      if (coords == null) return;

      final response = await ApiClient.post(
        '/api/v1/attendances/mobile/check-out',
        body: {
          'latitude': coords['latitude']?.toString(),
          'longitude': coords['longitude']?.toString(),
        },
      );
      if (!mounted) return;
      final json = jsonDecode(response.body);
      final ok =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          json is Map<String, dynamic> &&
          json['success'] == true;
      if (ok) {
        showTopAlert(
          context,
          'Явсан цаг амжилттай бүртгэгдлээ',
          type: TopAlertType.success,
        );
        await _loadAttendance();
        await _loadRecentHistory();
      } else {
        showTopAlert(
          context,
          json is Map
              ? (json['message']?.toString() ?? 'Алдаа гарлаа')
              : 'Алдаа гарлаа',
          type: TopAlertType.error,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showTopAlert(context, 'Алдаа: $e', type: TopAlertType.error);
    } finally {
      if (mounted) {
        setState(() {
          attendanceLoading = false;
          attendanceAction = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          child:
                              !deviceCanAccess
                                  ? Padding(
                                    key: ValueKey(deviceMessage ?? 'pending-device'),
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildDeviceBanner(),
                                  )
                                  : const SizedBox.shrink(
                                    key: ValueKey('no-banner'),
                                  ),
                        ),
                        if (deviceCanAccess && !canUseAttendance) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildAnketBanner(),
                          ),
                        ] else if (deviceCanAccess && !hasValidBankAccount) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildBankAccountBanner(),
                          ),
                        ],
                        LiveClockCard(isWorking: _isWorking),
                        const SizedBox(height: 16),
                        _buildShiftCard(),
                        const SizedBox(height: 16),
                        _buildTodayAttendanceCard(),
                        const SizedBox(height: 12),
                        _buildHrQuickActions(),
                        const SizedBox(height: 20),
                        _buildRecentHistorySection(),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: _buildActionButtons(),
                  ),
                  if (attendanceLoading) _buildLoadingOverlay(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFCC80)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.phonelink_lock, color: Color(0xFFEF6C00), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              deviceMessage ?? ApiClient.devicePendingMessage,
              style: GoogleFonts.onest(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF5D4037),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnketBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.assignment_late_outlined,
            color: Color(0xFFEF6C00),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Анкет бөглөлт $anketPercent%. Ирсэн Явсан цаг ашиглахын тулд профайлаа 90%-аас дээш бөглөнө үү.',
              style: GoogleFonts.onest(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF5D4037),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankAccountBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA5D6A7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.account_balance_outlined, color: Color(0xFF2E7D32), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ирсэн Явсан цаг ашиглахын тулд профайл дээр 10 оронтой банкны дансаа бөглөнө үү.',
              style: GoogleFonts.onest(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1B5E20),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.neon.withValues(alpha: 0.16),
            backgroundImage:
                profileImageUrl != null && profileImageUrl!.isNotEmpty
                    ? NetworkImage(profileImageUrl!)
                    : null,
            child:
                profileImageUrl == null || profileImageUrl!.isEmpty
                    ? Icon(
                      Icons.person_outline,
                      color: AppTheme.neon,
                      size: 22,
                    )
                    : null,
          ),
          Expanded(
            child: Text(
              'Ирц бүртгэл',
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _darkText,
              ),
            ),
          ),
          const NotificationBellButton(),
        ],
      ),
    );
  }

  Widget _buildShiftCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Өглөөний ээлж',
                  style: GoogleFonts.onest(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Таны ажлын цагийн хуваарь',
                  style: GoogleFonts.onest(fontSize: 12, color: _mutedText),
                ),
                const SizedBox(height: 10),
                Text(
                  '09:00 – 18:00',
                  style: GoogleFonts.onest(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _darkText,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _lightBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: _lightBlueAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Төв оффис, Улаанбаатар',
                        style: GoogleFonts.onest(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _lightBlueAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _lightBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.schedule_outlined,
              color: _lightBlueAccent,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspectionEntry() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InspectionHubScreen()),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors:
                  AppTheme.isDark
                      ? const [Color(0xFF1A2420), Color(0xFF121A17)]
                      : const [Color(0xFFE8F5F1), Color(0xFFDCE8F2)],
            ),
            border: Border.all(color: AppTheme.neon.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.fact_check_rounded,
                  color: AppTheme.neon,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Техник хүлээлцэх',
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _darkText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Толгой · чиргүүл · дугуй · тоормос…',
                      style: GoogleFonts.onest(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppTheme.neon),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssistEntry() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AssistMapScreen()),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors:
                  AppTheme.isDark
                      ? const [Color(0xFF1A2420), Color(0xFF121A17)]
                      : const [Color(0xFFE8F5F1), Color(0xFFDCE8F2)],
            ),
            border: Border.all(color: AppTheme.neon.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.sos_rounded,
                  color: AppTheme.neon,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Замын тусламж',
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _darkText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Дугуй · аккум · шатахуун · чирэх…',
                      style: GoogleFonts.onest(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppTheme.neon),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayAttendanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Өнөөдрийн ирц',
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _darkText,
            ),
          ),
          const SizedBox(height: 14),
          _buildAttendanceRow(
            icon: Icons.login_rounded,
            iconBg: _lightBlue,
            iconColor: _lightBlueAccent,
            label: 'Ирсэн',
            time: _formatTime(checkInTime),
          ),
          const SizedBox(height: 10),
          _buildAttendanceRow(
            icon: Icons.logout_rounded,
            iconBg: _lightGrey,
            iconColor: _mutedText,
            label: 'Явсан',
            time: _formatTime(checkOutTime),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceRow({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required String time,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.onest(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _darkText,
            ),
          ),
        ),
        Text(
          time,
          style: GoogleFonts.onest(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: time == '--:--' ? _mutedText : _darkText,
          ),
        ),
      ],
    );
  }

  Widget _buildHrQuickActions() {
    return Container(
      decoration: AppTheme.cardDecoration(radius: 14),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _hrActionTile(
                icon: Icons.access_time_rounded,
                title: 'Ирцийн нөхөлт',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AttendanceCorrectionScreen(),
                    ),
                  );
                  if (mounted) await _loadRecentHistory();
                },
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppTheme.borderColor,
            ),
            Expanded(
              child: _hrActionTile(
                icon: Icons.event_available_outlined,
                title: 'Чөлөөний хүсэлт',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LeaveRequestScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hrActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.lightTeal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _primaryTeal, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.onest(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _darkText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentHistorySection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Сүүлийн түүх',
              style: GoogleFonts.onest(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _darkText,
              ),
            ),
            GestureDetector(
              onTap: _openFullHistory,
              child: Text(
                'Бүгдийг харах',
                style: GoogleFonts.onest(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _primaryTeal,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_recentHistory.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
            decoration: AppTheme.cardDecoration(radius: 14),
            child: Text(
              'Ирцийн түүх байхгүй',
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 13,
                color: _mutedText,
              ),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < _recentHistory.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                AttendanceHistoryTile(item: _recentHistory[i]),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(child: _buildCheckInButton()),
        const SizedBox(width: 12),
        Expanded(child: _buildCheckOutButton()),
      ],
    );
  }

  Widget _buildCheckInButton() {
    final isLoading = attendanceLoading && attendanceAction == 'checkIn';
    final enabled = !attendanceLoading && canTapAttendance;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? _checkIn : null,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 42,
          decoration: BoxDecoration(
            color:
                enabled ? AppTheme.neon : AppTheme.neon.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppTheme.neon.withValues(alpha: enabled ? 0.28 : 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.onNeon,
                  ),
                )
              else
                Icon(Icons.login_rounded, color: AppTheme.onNeon, size: 17),
              const SizedBox(width: 8),
              Text(
                'Ирсэн',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onNeon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckOutButton() {
    final isLoading = attendanceLoading && attendanceAction == 'checkOut';
    final enabled = !attendanceLoading && canTapAttendance;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? _checkOut : null,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.neon.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _primaryTeal,
                  ),
                )
              else
                Icon(Icons.logout_rounded, color: _primaryTeal, size: 18),
              const SizedBox(width: 8),
              Text(
                'Явсан',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color:
                      enabled
                          ? _primaryTeal
                          : _primaryTeal.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: 1,
          duration: const Duration(milliseconds: 180),
          child: ColoredBox(
            color: AppTheme.screenBg.withValues(alpha: 0.55),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: _primaryTeal,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      attendanceAction == 'checkOut'
                          ? 'Явсан цаг бүртгэж байна...'
                          : 'Ирсэн цаг бүртгэж байна...',
                      style: GoogleFonts.onest(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _darkText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Self-contained clock so the 1s tick only rebuilds this card (not the whole home screen).
class LiveClockCard extends StatefulWidget {
  final bool isWorking;

  const LiveClockCard({super.key, required this.isWorking});

  @override
  State<LiveClockCard> createState() => _LiveClockCardState();
}

class _LiveClockCardState extends State<LiveClockCard> {
  static const _clockLabelColor = AppTheme.lightMuted;
  static const _clockTimeColor = AppTheme.ink;
  static const _clockSecondsColor = Color(0xFF6B7580);
  // TODO(redesign phase 2): this badge is removed with the shift card.
  // Light green on the fixed dark-green pill, readable in both modes.
  static const _statusGreen = Color(0xFF7FD3A2);
  static const _statusGreenBg = Color(0xFF0D3D32);

  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('HH:mm').format(_now);
    final secondsStr = DateFormat('ss').format(_now);
    final dateStr = DateFormat('MMMM d, yyyy').format(_now);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              AppTheme.isDark
                  ? const [Color(0xFF1A2420), Color(0xFF151C22)]
                  : const [Color(0xFFE8EEF7), Color(0xFFDDE8F5)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            height: 116,
            child: CustomPaint(
              painter: _AnalogClockPainter(_now),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      timeStr,
                      style: GoogleFonts.onest(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.isDark ? Colors.white : _clockTimeColor,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      secondsStr,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _clockSecondsColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  dateStr,
                  style: GoogleFonts.onest(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _clockLabelColor,
                  ),
                ),
                if (widget.isWorking) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _statusGreenBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _statusGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Ажиллаж байна',
                          style: GoogleFonts.onest(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _statusGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalogClockPainter extends CustomPainter {
  final DateTime time;

  _AnalogClockPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final facePaint =
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius - 2, facePaint);

    final borderPaint =
        Paint()
          ..color = const Color(0xFFE8E8E8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
    canvas.drawCircle(center, radius - 2, borderPaint);

    final tickPaint =
        Paint()
          ..color = const Color(0xFFCCCCCC)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;

    final numPaint = TextPainter(textDirection: TextDirection.ltr);

    for (var i = 1; i <= 12; i++) {
      final angle = (i * 30 - 90) * math.pi / 180;
      final outer = Offset(
        center.dx + (radius - 14) * math.cos(angle),
        center.dy + (radius - 14) * math.sin(angle),
      );
      final inner = Offset(
        center.dx + (radius - 22) * math.cos(angle),
        center.dy + (radius - 22) * math.sin(angle),
      );
      canvas.drawLine(inner, outer, tickPaint);

      numPaint.text = TextSpan(
        text: '$i',
        style: GoogleFonts.onest(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF555555),
        ),
      );
      numPaint.layout();
      final textOffset = Offset(
        center.dx + (radius - 34) * math.cos(angle) - numPaint.width / 2,
        center.dy + (radius - 34) * math.sin(angle) - numPaint.height / 2,
      );
      numPaint.paint(canvas, textOffset);
    }

    final hour = time.hour % 12 + time.minute / 60.0;
    final minute = time.minute + time.second / 60.0;
    final second = time.second.toDouble();

    _drawHand(
      canvas,
      center,
      hour * 30,
      radius * 0.45,
      3.5,
      const Color(0xFF1A1A1A),
    );
    _drawHand(
      canvas,
      center,
      minute * 6,
      radius * 0.62,
      2.5,
      const Color(0xFF1A1A1A),
    );
    _drawHand(
      canvas,
      center,
      second * 6,
      radius * 0.68,
      1.2,
      const Color(0xFFE53935),
    );

    canvas.drawCircle(center, 4, Paint()..color = const Color(0xFF1A1A1A));
  }

  void _drawHand(
    Canvas canvas,
    Offset center,
    double degrees,
    double length,
    double width,
    Color color,
  ) {
    final angle = (degrees - 90) * math.pi / 180;
    final end = Offset(
      center.dx + length * math.cos(angle),
      center.dy + length * math.sin(angle),
    );
    final paint =
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, end, paint);
  }

  @override
  bool shouldRepaint(covariant _AnalogClockPainter oldDelegate) =>
      oldDelegate.time != time;
}
