import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

import '../assist/assist_map_screen.dart';
import '../color/color.dart';
import '../constants/work_shift.dart';
import '../features/attendance_correction/attendance_correction.dart';
import '../features/attendance_history/attendance_history.dart';
import '../features/leave_request/leave_request.dart';
import '../inspection/screens/inspection_hub_screen.dart';
import '../screen/profile.dart';
import '../services/api_client.dart';
import '../services/device_settings_service.dart';
import '../services/location_service.dart';
import '../services/mobile_session_store.dart';
import '../widgets/hero_header.dart';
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
    _scheduleMinuteTick();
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
      _syncClock();
      _scheduleMinuteTick();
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
    _minuteTimer?.cancel();
    _minuteNow.dispose();
    _today.dispose();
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

  // ── Clock: ticks when the minute changes, rebuilds only time and road ──

  static const _weekdaysMn = [
    'Даваа',
    'Мягмар',
    'Лхагва',
    'Пүрэв',
    'Баасан',
    'Бямба',
    'Ням',
  ];

  final ValueNotifier<DateTime> _minuteNow = ValueNotifier(_minuteOf(DateTime.now()));
  final ValueNotifier<DateTime> _today = ValueNotifier(_dateOnly(DateTime.now()));
  Timer? _minuteTimer;

  static DateTime _minuteOf(DateTime t) =>
      DateTime(t.year, t.month, t.day, t.hour, t.minute);

  static DateTime _dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

  void _scheduleMinuteTick() {
    _minuteTimer?.cancel();
    final now = DateTime.now();
    final next = _minuteOf(now).add(const Duration(minutes: 1));
    _minuteTimer = Timer(next.difference(now), () {
      if (!mounted) return;
      _syncClock();
      _scheduleMinuteTick();
    });
  }

  void _syncClock() {
    final now = DateTime.now();
    _minuteNow.value = _minuteOf(now);
    final day = _dateOnly(now);
    if (day != _today.value) _today.value = day;
  }

  String _mnDate(DateTime d) =>
      '${d.month}-р сарын ${d.day}, ${_weekdaysMn[d.weekday - 1]}';

  DateTime? _parseLocal(String? iso) {
    if (iso == null) return null;
    try {
      return DateTime.parse(iso).toLocal();
    } catch (_) {
      return null;
    }
  }

  String get _statusText {
    if (checkInTime == null) return 'Ирц бүртгээгүй';
    if (checkOutTime == null) return 'Ажиллаж байна';
    return 'Өдөр дууссан';
  }

  /// Share of the shift that has passed: 0 before check-in, frozen at the
  /// check-out time after check-out.
  double _shiftProgress(DateTime now) {
    final checkIn = _parseLocal(checkInTime);
    if (checkIn == null) return 0;
    final at = _parseLocal(checkOutTime) ?? now;
    final start = WorkShift.startOn(at);
    final end = WorkShift.endOn(at);
    final total = end.difference(start).inSeconds;
    if (total <= 0) return 0;
    final done = at.difference(start).inSeconds / total;
    return done.clamp(0.0, 1.0).toDouble();
  }

  // ── Layout ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: heroOverlayStyle(),
      child: ColoredBox(
        color: AppTheme.screenBg,
        child: Column(
          children: [
            // Status bar strip stays green while the page scrolls under it.
            Container(height: topInset, color: AppTheme.hero),
            Expanded(
              child: Stack(
                children: [
                  Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHero(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildWarning(),
                                    _buildRow(
                                      icon: Icons.schedule_rounded,
                                      title: 'Ирцийн нөхөлт',
                                      onTap: () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (_) =>
                                                    const AttendanceCorrectionScreen(),
                                          ),
                                        );
                                        if (mounted) await _loadRecentHistory();
                                      },
                                    ),
                                    _buildRow(
                                      icon: Icons.event_available_outlined,
                                      title: 'Чөлөөний хүсэлт',
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (_) => const LeaveRequestScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 6),
                                    _buildRecentHistorySection(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _buildActionButtons(),
                    ],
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

  Widget _buildHero() {
    final name = mobileSessionStore.userName;
    return HeroHeader(
      includeTopInset: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HeroAvatar(name: name, imageUrl: profileImageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isNotEmpty ? name : 'Хэрэглэгч',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.onest(
                        fontSize: 17,
                        height: 23 / 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    ValueListenableBuilder<DateTime>(
                      valueListenable: _today,
                      builder:
                          (context, day, _) => Text(
                            _mnDate(day),
                            style: GoogleFonts.onest(
                              fontSize: 14,
                              height: 19 / 14,
                              color: AppTheme.heroMuted,
                            ),
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const NotificationBellButton(onHero: true),
            ],
          ),
          const SizedBox(height: 30),
          ValueListenableBuilder<DateTime>(
            valueListenable: _minuteNow,
            builder:
                (context, now, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    DateFormat('HH:mm').format(now),
                    style: GoogleFonts.onest(
                      fontSize: 84,
                      height: 80 / 84,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -4,
                      color: Colors.white,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _statusText,
            style: GoogleFonts.onest(
              fontSize: 18,
              height: 25 / 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          ValueListenableBuilder<DateTime>(
            valueListenable: _minuteNow,
            builder: (context, now, _) {
              final progress = _shiftProgress(now);
              return Semantics(
                label: 'Ээлжийн явц ${(progress * 100).round()}%',
                image: true,
                child: AspectRatio(
                  aspectRatio: ShiftRoadPainter.viewWidth /
                      ShiftRoadPainter.viewHeight,
                  child: CustomPaint(
                    painter: ShiftRoadPainter(
                      progress: progress,
                      ringColor: AppTheme.hero,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(WorkShift.startLabel, style: _shiftEdgeStyle),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  WorkShift.description,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.heroMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(WorkShift.endLabel, style: _shiftEdgeStyle),
            ],
          ),
        ],
      ),
    );
  }

  TextStyle get _shiftEdgeStyle => GoogleFonts.onest(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  // ── Warning box: same conditions, order and texts as the old banners ────

  Widget _buildWarning() {
    Widget box;
    if (!deviceCanAccess) {
      box = _warningBox(
        key: ValueKey(deviceMessage ?? 'pending-device'),
        text: deviceMessage ?? ApiClient.devicePendingMessage,
      );
    } else if (!canUseAttendance) {
      box = _warningBox(
        key: const ValueKey('anket-banner'),
        text:
            'Анкет бөглөлт $anketPercent%. Ирсэн Явсан цаг ашиглахын тулд профайлаа 90%-аас дээш бөглөнө үү.',
        actionLabel: 'Профайл бөглөх',
      );
    } else if (!hasValidBankAccount) {
      box = _warningBox(
        key: const ValueKey('bank-banner'),
        text:
            'Ирсэн Явсан цаг ашиглахын тулд профайл дээр 10 оронтой банкны дансаа бөглөнө үү.',
        actionLabel: 'Данс нэмэх',
      );
    } else {
      box = const SizedBox.shrink(key: ValueKey('no-banner'));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: box,
    );
  }

  Future<void> _openProfileForm() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
    if (updated == true) {
      await mobileSessionStore.refreshProfile(force: true);
    }
  }

  Widget _warningBox({
    required Key key,
    required String text,
    String? actionLabel,
  }) {
    return Padding(
      key: key,
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.warningBg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.warningIcon,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      height: 21 / 15,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.warningText,
                    ),
                  ),
                ),
              ],
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton(
                  onPressed: _openProfileForm,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.hero,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    actionLabel,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Rows ─────────────────────────────────────────────────────────────────

  Widget _buildRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.line)),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.accent, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    title,
                    style: GoogleFonts.onest(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.text,
                    ),
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppTheme.muted, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  // ── Сүүлийн түүх: the latest day before today ────────────────────────────

  AttendanceHistoryItem? get _latestPastDay {
    final today = _dateOnly(DateTime.now());
    AttendanceHistoryItem? best;
    DateTime? bestDay;
    for (final item in _recentHistory) {
      final day = item.workDay;
      if (day == null || !day.isBefore(today)) continue;
      if (bestDay == null || day.isAfter(bestDay)) {
        best = item;
        bestDay = day;
      }
    }
    return best;
  }

  Color _historyStatusColor(AttendanceHistoryItem item) {
    switch (item.status) {
      case 'present':
        return AppTheme.accent;
      case 'late':
        return AppTheme.late;
      case 'absent':
        return AppTheme.danger;
      default:
        return item.statusColor();
    }
  }

  Widget _buildRecentHistorySection() {
    final item = _latestPastDay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Сүүлийн түүх',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
            ),
            TextButton(
              onPressed: _openFullHistory,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.accent,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: Text(
                'Бүгдийг харах',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (item == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Ирцийн түүх байхгүй',
              style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.dateLabel(),
                        style: GoogleFonts.onest(
                          fontSize: 16,
                          height: 21 / 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.text,
                        ),
                      ),
                      Text(
                        item.totalLabel(),
                        style: GoogleFonts.onest(
                          fontSize: 14,
                          height: 19 / 14,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.shiftRange(),
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        height: 21 / 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      item.statusLabel(),
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        height: 19 / 14,
                        fontWeight: FontWeight.w600,
                        color: _historyStatusColor(item),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Fixed attendance buttons ─────────────────────────────────────────────

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _attendanceButton(
              label: 'Ирсэн',
              icon: Icons.login_rounded,
              time: _formatTime(checkInTime),
              highlighted: checkInTime == null,
              loading: attendanceLoading && attendanceAction == 'checkIn',
              onTap: _checkIn,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _attendanceButton(
              label: 'Явсан',
              icon: Icons.logout_rounded,
              time: _formatTime(checkOutTime),
              highlighted: checkInTime != null && checkOutTime == null,
              loading: attendanceLoading && attendanceAction == 'checkOut',
              onTap: _checkOut,
            ),
          ),
        ],
      ),
    );
  }

  /// Yellow marks the next step only. Taps follow the same rules as before:
  /// both buttons work whenever [canTapAttendance] is true and nothing is
  /// loading.
  Widget _attendanceButton({
    required String label,
    required IconData icon,
    required String time,
    required bool highlighted,
    required bool loading,
    required Future<void> Function() onTap,
  }) {
    final enabled = !attendanceLoading && canTapAttendance;
    final Color bg;
    final Color fg;
    final Color border;
    if (!canTapAttendance) {
      bg = AppTheme.blockedBg;
      fg = AppTheme.blockedFg;
      border = AppTheme.blockedBg;
    } else if (highlighted) {
      bg = AppTheme.action;
      fg = AppTheme.onAction;
      border = AppTheme.action;
    } else {
      bg = AppTheme.card;
      fg = AppTheme.text;
      border = AppTheme.controlBorder;
    }
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: border, width: 2),
    );

    return Material(
      color: bg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: shape,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 70),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 26,
                  height: 26,
                  child:
                      loading
                          ? Padding(
                            padding: const EdgeInsets.all(3),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: fg,
                            ),
                          )
                          : Icon(icon, color: fg, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.onest(
                          fontSize: 18,
                          height: 23 / 18,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                      Text(
                        time,
                        maxLines: 1,
                        style: GoogleFonts.onest(
                          fontSize: 15,
                          height: 20 / 15,
                          fontWeight: FontWeight.w500,
                          color: fg,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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

/// The road in the Home hero (design/html/2-home.html). Drawn in the mockup's
/// 350 x 112 box and scaled to the available width.
class ShiftRoadPainter extends CustomPainter {
  ShiftRoadPainter({required this.progress, required this.ringColor});

  /// 0..1 along the road, by length.
  final double progress;

  /// Ring around the truck: the hero color, so it cuts out of the road.
  final Color ringColor;

  static const double viewWidth = 350;
  static const double viewHeight = 112;
  static const Color _dashColor = Color(0xFF7FB593);

  static Path _road() =>
      Path()
        ..moveTo(18, 86)
        ..cubicTo(120, -20, 220, 158, 332, 34);

  static final Path _truckBody =
      Path()
        ..addRect(const Rect.fromLTRB(-11, -7, 2, 5))
        ..moveTo(2, -3)
        ..lineTo(7, -3)
        ..lineTo(11, 1)
        ..lineTo(11, 5)
        ..lineTo(2, 5)
        ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / viewWidth;
    canvas.save();
    canvas.scale(scale);

    final road = _road();
    final metric = road.computeMetrics().first;
    final length = metric.length;
    final t = progress.clamp(0.0, 1.0).toDouble();

    final roadPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.heroDeep;
    canvas.drawPath(road, roadPaint);

    if (t > 0) {
      canvas.drawPath(
        metric.extractPath(0, length * t),
        roadPaint..color = Colors.white,
      );
    }

    final dashPaint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = _dashColor;
    for (double d = 0; d < length; d += 18) {
      canvas.drawPath(
        metric.extractPath(d, math.min(d + 9, length)),
        dashPaint,
      );
    }

    final at = metric.getTangentForOffset(length * t)?.position ??
        const Offset(18, 86);
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.drawCircle(Offset.zero, 21, Paint()..color = AppTheme.action);
    canvas.drawCircle(
      Offset.zero,
      21,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = ringColor,
    );
    final ink = Paint()..color = AppTheme.onAction;
    canvas.drawPath(_truckBody, ink);
    final wheelRim =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppTheme.action;
    for (final x in const [-6.0, 6.0]) {
      canvas.drawCircle(Offset(x, 6), 3, ink);
      canvas.drawCircle(Offset(x, 6), 3, wheelRim);
    }
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ShiftRoadPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.ringColor != ringColor;
}
