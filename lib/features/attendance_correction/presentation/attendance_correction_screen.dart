import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/custom_date_time_picker.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/attendance_correction_models.dart';
import '../data/attendance_correction_repository.dart';
import 'widgets/correction_form_card.dart';
import 'widgets/correction_request_card.dart';

class AttendanceCorrectionScreen extends StatefulWidget {
  const AttendanceCorrectionScreen({
    super.key,
    this.repository = const AttendanceCorrectionRepository(),
  });

  final AttendanceCorrectionRepository repository;

  @override
  State<AttendanceCorrectionScreen> createState() => _AttendanceCorrectionScreenState();
}

class _AttendanceCorrectionScreenState extends State<AttendanceCorrectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  String _correctionType = 'missed_check_in';
  DateTime? _workDate;
  DateTime? _checkInAt;
  DateTime? _checkOutAt;
  bool _loading = false;
  bool _listLoading = false;
  bool _authed = false;
  List<AttendanceCorrectionItem> _requests = [];

  static final _displayFmt = DateFormat('MM/dd HH:mm');

  AttendanceCorrectionRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final hasSession = token != null && token.isNotEmpty;
    setState(() => _authed = hasSession);
    if (hasSession) _loadRequests();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  DateTime _combineWorkDateWithTime(DateTime time) {
    final work = _workDate ?? DateTime(time.year, time.month, time.day);
    final sameDay =
        time.year == work.year && time.month == work.month && time.day == work.day;
    if (!sameDay) {
      return DateTime(time.year, time.month, time.day, time.hour, time.minute);
    }
    return DateTime(work.year, work.month, work.day, time.hour, time.minute);
  }

  Future<void> _loadRequests() async {
    if (!mounted) return;
    setState(() => _listLoading = true);
    try {
      final list = await _repo.fetchMine();
      if (!mounted) return;
      setState(() => _requests = list);
    } catch (e) {
      debugPrint('Correction list error: $e');
    } finally {
      if (mounted) setState(() => _listLoading = false);
    }
  }

  Future<void> _pickWorkDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _workDate ?? now,
      firstDate: now.subtract(const Duration(days: 14)),
      lastDate: now,
      helpText: 'Ажлын өдөр',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _workDate = DateTime(picked.year, picked.month, picked.day);
      if (_checkInAt != null) {
        _checkInAt = _combineWorkDateWithTime(_checkInAt!);
      }
      if (_checkOutAt != null) {
        _checkOutAt = _combineWorkDateWithTime(_checkOutAt!);
      }
    });
  }

  Future<void> _pickDateTime({required bool isCheckIn}) async {
    if (_workDate == null) {
      showAppSnack(context, 'Эхлээд ажлын өдөр сонгоно уу', error: true);
      return;
    }

    final current = isCheckIn ? _checkInAt : _checkOutAt;
    final initial = current ?? _workDate!.add(const Duration(hours: 9));
    final picked = await showCustomDateTimePicker(
      context: context,
      title: isCheckIn ? 'Ирсэн цаг' : 'Явсан цаг',
      initial: initial,
      minDate: _workDate!,
      maxDate: _workDate!.add(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;

    setState(() {
      final combined = _combineWorkDateWithTime(picked);
      if (isCheckIn) {
        _checkInAt = combined;
        if (_checkOutAt != null && !_checkOutAt!.isAfter(_checkInAt!)) {
          _checkOutAt = _checkInAt!.add(const Duration(hours: 8));
        }
      } else {
        _checkOutAt = combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_authed) {
      showAppSnack(context, 'Хэрэглэгчийн мэдээлэл олдсонгүй', error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_workDate == null) {
      showAppSnack(context, 'Ажлын өдөр сонгоно уу', error: true);
      return;
    }

    final needsIn = _correctionType == 'missed_check_in' || _correctionType == 'missed_both';
    final needsOut = _correctionType == 'missed_check_out' || _correctionType == 'missed_both';

    if (needsIn && _checkInAt == null) {
      showAppSnack(context, 'Ирсэн цаг сонгоно уу', error: true);
      return;
    }
    if (needsOut && _checkOutAt == null) {
      showAppSnack(context, 'Явсан цаг сонгоно уу', error: true);
      return;
    }
    if (_checkInAt != null && _checkOutAt != null && !_checkOutAt!.isAfter(_checkInAt!)) {
      showAppSnack(context, 'Явсан цаг нь ирсэн цагаас хойш байх ёстой', error: true);
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await _repo.create(
        AttendanceCorrectionCreatePayload(
          workDate: _workDate!,
          correctionType: _correctionType,
          requestedCheckInAt: needsIn ? _checkInAt : null,
          requestedCheckOutAt: needsOut ? _checkOutAt : null,
          reason: _reasonController.text.trim(),
        ),
      );
      if (!mounted) return;
      if (result.ok) {
        _reasonController.clear();
        setState(() {
          _workDate = null;
          _checkInAt = null;
          _checkOutAt = null;
        });
        await _loadRequests();
        if (mounted) {
          showAppSnack(context, result.message ?? 'Амжилттай илгээгдлээ', ok: true);
        }
      } else if (mounted) {
        showAppSnack(context, result.message ?? 'Илгээхэд алдаа гарлаа', error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Ирцийн нөхөлт', showBack: true),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CorrectionFormCard(
                      formKey: _formKey,
                      reasonController: _reasonController,
                      correctionType: _correctionType,
                      workDate: _workDate,
                      checkInAt: _checkInAt,
                      checkOutAt: _checkOutAt,
                      loading: _loading,
                      onCorrectionTypeChanged: (v) => setState(() {
                        _correctionType = v;
                        if (v == 'missed_check_in') _checkOutAt = null;
                        if (v == 'missed_check_out') _checkInAt = null;
                      }),
                      onPickWorkDate: _pickWorkDate,
                      onPickCheckIn: () => _pickDateTime(isCheckIn: true),
                      onPickCheckOut: () => _pickDateTime(isCheckIn: false),
                      onSubmit: _submit,
                    ),
                    const SizedBox(height: 28),
                    _buildListHeader(),
                    const SizedBox(height: 4),
                    _buildRequestList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: MainButton(
          label: 'Илгээх',
          icon: Icons.send_rounded,
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ),
    );
  }

  Widget _buildListHeader() {
    return SectionTitle(
      _listLoading ? 'Миний хүсэлтүүд' : 'Миний хүсэлтүүд (${_requests.length})',
    );
  }

  Widget _buildRequestList() {
    if (_listLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.accent,
            strokeWidth: 2.5,
          ),
        ),
      );
    }
    if (_requests.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'Илгээсэн хүсэлт байхгүй',
        padding: EdgeInsets.symmetric(vertical: 24, horizontal: 8),
      );
    }

    return Column(
      children: _requests
          .map(
            (item) => CorrectionRequestCard(
              item: item,
              displayFmt: _displayFmt,
            ),
          )
          .toList(),
    );
  }
}
