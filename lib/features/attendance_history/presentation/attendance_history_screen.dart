import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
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
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Ирцийн түүх', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: _buildMonthBar(),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.neon,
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
          onPressed: () => _shiftMonth(-1),
          icon: Icon(
            Icons.chevron_left,
            color: AppTheme.darkText,
          ),
        ),
        Expanded(
          child: Text(
            attendanceMonthTitle(_month),
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
        ),
        IconButton(
          onPressed: _canGoForward ? () => _shiftMonth(1) : null,
          icon: Icon(
            Icons.chevron_right,
            color: _canGoForward ? AppTheme.darkText : AppTheme.mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 80),
          Center(
            child: CircularProgressIndicator(
              color: AppTheme.primaryTeal,
              strokeWidth: 2.5,
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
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
                  'Энэ сард ирцийн бүртгэл байхгүй',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) => AttendanceHistoryTile(item: _items[index]),
    );
  }
}
