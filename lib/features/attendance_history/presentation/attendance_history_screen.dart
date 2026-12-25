import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/attendance_history_models.dart';
import '../data/attendance_history_repository.dart';
import 'widgets/attendance_history_tile.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({
    super.key,
    this.repository = const AttendanceHistoryRepository(),
  });

  final AttendanceHistoryRepository repository;

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  late DateTime _month;
  List<AttendanceHistoryItem> _items = const [];
  bool _loading = true;

  AttendanceHistoryRepository get _repo => widget.repository;

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  bool get _canGoForward {
    return _month.isBefore(_currentMonth);
  }

  @override
  void initState() {
    super.initState();
    _month = _currentMonth;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await _repo.fetchMonth(attendanceMonthKey(_month));
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    if (next.isAfter(_currentMonth)) return;
    setState(() => _month = next);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Ирцийн түүх', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: _buildMonthBar(),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.accent,
                onRefresh: _load,
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthBar() {
    return Row(
      children: [
        IconButton(
          tooltip: 'Өмнөх сар',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => _shiftMonth(-1),
          icon: Icon(Icons.chevron_left_rounded, size: 28, color: AppTheme.text),
        ),
        Expanded(
          child: Text(
            attendanceMonthTitle(_month),
            textAlign: TextAlign.center,
            style: GoogleFonts.onest(
              fontSize: 19,
              height: 26 / 19,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Дараагийн сар',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: _canGoForward ? () => _shiftMonth(1) : null,
          icon: Icon(
            Icons.chevron_right_rounded,
            size: 28,
            color: _canGoForward ? AppTheme.text : AppTheme.controlBorder,
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: CircularProgressIndicator(
              color: AppTheme.accent,
              strokeWidth: 2.5,
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: const [
          EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Энэ сард ирцийн бүртгэл байхгүй',
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: _items.length,
      itemBuilder: (context, index) => AttendanceHistoryTile(item: _items[index]),
    );
  }
}
