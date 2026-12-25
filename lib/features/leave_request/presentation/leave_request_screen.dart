import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/custom_date_time_picker.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/leave_request_models.dart';
import '../data/leave_request_repository.dart';
import 'widgets/leave_form_card.dart';
import 'widgets/leave_request_card.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({
    super.key,
    this.repository = const LeaveRequestRepository(),
  });

  final LeaveRequestRepository repository;

  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  String _leaveType = 'paid';
  DateTime? _startAt;
  DateTime? _endAt;
  bool _loading = false;
  bool _listLoading = false;
  bool _authed = false;
  List<LeaveRequestItem> _requests = [];

  static final _displayFmt = DateFormat('MM/dd HH:mm');

  LeaveRequestRepository get _repo => widget.repository;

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

  double? get _calculatedHours {
    if (_startAt == null || _endAt == null) return null;
    if (!_endAt!.isAfter(_startAt!)) return null;
    final minutes = _endAt!.difference(_startAt!).inMinutes;
    return (minutes / 60 * 100).round() / 100;
  }

  Future<void> _loadRequests() async {
    if (!mounted) return;
    setState(() => _listLoading = true);
    try {
      final list = await _repo.fetchMine();
      if (!mounted) return;
      setState(() => _requests = list);
    } catch (e) {
      debugPrint('Leave list error: $e');
    } finally {
      if (mounted) setState(() => _listLoading = false);
    }
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final current = isStart ? _startAt : _endAt;
    final picked = await showCustomDateTimePicker(
      context: context,
      title: isStart ? 'Эхлэх цаг' : 'Дуусах цаг',
      initial: current ?? DateTime.now(),
      minDate: DateTime.now().subtract(const Duration(days: 30)),
      maxDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (isStart) {
        _startAt = picked;
        if (_endAt != null && !_endAt!.isAfter(_startAt!)) {
          _endAt = _startAt!.add(const Duration(hours: 1));
        }
      } else {
        _endAt = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_authed) {
      showAppSnack(context, 'Хэрэглэгчийн мэдээлэл олдсонгүй', error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_startAt == null || _endAt == null) {
      showAppSnack(context, 'Эхлэх, дуусах цаг сонгоно уу', error: true);
      return;
    }
    if (!_endAt!.isAfter(_startAt!)) {
      showAppSnack(context, 'Дуусах цаг эхлэх цагаас хойш байх ёстой', error: true);
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await _repo.create(
        LeaveCreatePayload(
          leaveType: _leaveType,
          startAt: _startAt!,
          endAt: _endAt!,
          reason: _reasonController.text.trim(),
        ),
      );
      if (!mounted) return;
      if (result.ok) {
        _reasonController.clear();
        setState(() {
          _startAt = null;
          _endAt = null;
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
            const ScreenHeader(title: 'Чөлөөний хүсэлт', showBack: true),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LeaveFormCard(
                      formKey: _formKey,
                      reasonController: _reasonController,
                      leaveType: _leaveType,
                      startAt: _startAt,
                      endAt: _endAt,
                      calculatedHours: _calculatedHours,
                      loading: _loading,
                      onLeaveTypeChanged: (v) => setState(() => _leaveType = v),
                      onPickStart: () => _pickDateTime(isStart: true),
                      onPickEnd: () => _pickDateTime(isStart: false),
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
            (item) => LeaveRequestCard(
              item: item,
              displayFmt: _displayFmt,
            ),
          )
          .toList(),
    );
  }
}
