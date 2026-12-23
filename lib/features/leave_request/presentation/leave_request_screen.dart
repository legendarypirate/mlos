import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/custom_date_time_picker.dart';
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
      title: isStart ? 'ЭХЛЭХ ЦАГ' : 'ДУУСАХ ЦАГ',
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хэрэглэгчийн мэдээлэл олдсонгүй'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_startAt == null || _endAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Эхлэх, дуусах цаг сонгоно уу'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (!_endAt!.isAfter(_startAt!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Дуусах цаг эхлэх цагаас хойш байх ёстой'),
          backgroundColor: Colors.red,
        ),
      );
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message ?? 'Амжилттай илгээгдлээ'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Илгээхэд алдаа гарлаа'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Чөлөөний хүсэлт', showBack: true),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(height: 16),
                    _buildListHeader(),
                    const SizedBox(height: 8),
                    _buildRequestList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListHeader() {
    return Row(
      children: [
        Text('Миний хүсэлтүүд', style: AppTheme.cardTitle),
        const SizedBox(width: 8),
        if (!_listLoading)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.lightTeal,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_requests.length}',
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryTeal,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRequestList() {
    if (_listLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryTeal,
            strokeWidth: 2.5,
          ),
        ),
      );
    }
    if (_requests.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: AppTheme.cardDecoration(radius: 12),
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 32,
              color: AppTheme.mutedText.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Илгээсэн хүсэлт байхгүй',
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: AppTheme.mutedText,
              ),
            ),
          ],
        ),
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
