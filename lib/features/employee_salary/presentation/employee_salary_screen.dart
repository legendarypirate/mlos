import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:skyradio/color/color.dart';
import 'package:skyradio/features/leave_request/presentation/widgets/leave_type_chip.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/employee_salary_models.dart';
import '../data/employee_salary_repository.dart';

class EmployeeSalaryScreen extends StatefulWidget {
  const EmployeeSalaryScreen({
    super.key,
    this.repository = const EmployeeSalaryRepository(),
  });

  final EmployeeSalaryRepository repository;

  @override
  State<EmployeeSalaryScreen> createState() => _EmployeeSalaryScreenState();
}

class _EmployeeSalaryScreenState extends State<EmployeeSalaryScreen> {
  static final _money = NumberFormat('#,##0');

  late DateTime _month;
  String _payoutMode = 'remaining';
  EmployeeSalaryDetail? _detail;
  bool _loading = true;
  String? _error;

  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  bool get _canGoForward => _month.isBefore(_currentMonth);

  @override
  void initState() {
    super.initState();
    _month = _currentMonth;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await widget.repository.fetch(
        month: salaryMonthKey(_month),
        payoutMode: _payoutMode,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _detail = null;
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    if (next.isAfter(_currentMonth)) return;
    setState(() => _month = next);
    _load();
  }

  void _setPayoutMode(String mode) {
    if (_payoutMode == mode) return;
    setState(() => _payoutMode = mode);
    _load();
  }

  String _mnt(num value) => '${_money.format(value.round())} ₮';

  String _days(num value) => '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)} өдөр';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'МИНИЙ ЦАЛИН', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: _buildMonthBar(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: LeaveTypeChip(
                      value: 'advance',
                      label: 'Урьдчилгаа',
                      selected: _payoutMode == 'advance',
                      onTap: () => _setPayoutMode('advance'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LeaveTypeChip(
                      value: 'remaining',
                      label: 'Сүүл цалин',
                      selected: _payoutMode == 'remaining',
                      onTap: () => _setPayoutMode('remaining'),
                    ),
                  ),
                ],
              ),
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
          icon: Icon(Icons.chevron_left, color: AppTheme.darkText),
        ),
        Expanded(
          child: Text(
            salaryMonthTitle(_month),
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
    if (_loading && _detail == null) {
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

    if (_error != null && _detail == null) {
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
                  Icons.error_outline,
                  size: 32,
                  color: AppTheme.mutedText.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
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

    final detail = _detail!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.cardDecoration(radius: 12),
          child: Column(
            children: [
              Text(
                detail.payoutLabel,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _mnt(detail.payoutAmount),
                style: GoogleFonts.nunito(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.neon,
                ),
              ),
              if ((detail.departmentName ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  detail.departmentName!,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: AppTheme.mutedText,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        _card(
          title: 'Ажилласан',
          child: Column(
            children: [
              _row('Ажиллах', _days(detail.expectedDays)),
              _row('Тооцох', _days(detail.billableDays)),
              _row('Илүү', _days(detail.overtimeDays)),
              _row('Тасалсан', _days(detail.absentDays)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _componentCard(detail.primary, detail.isAdvance),
        if (detail.other != null) ...[
          const SizedBox(height: 10),
          _componentCard(detail.other!, detail.isAdvance),
        ],
        if (detail.note.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _card(
            title: 'Тэмдэглэл',
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                detail.note,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppTheme.darkText,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _componentCard(EmployeeSalaryComponent component, bool highlightAdvance) {
    return _card(
      title: component.typeLabel,
      child: Column(
        children: [
          _row('Цалин', _mnt(component.salary)),
          _row('Нийт олговол', _mnt(component.grossPay)),
          if (component.absentDeduction != 0)
            _row('Тасалсан', '-${_mnt(component.absentDeduction)}', danger: true),
          if (!component.withoutNdsh) ...[
            _row('НДШ', '-${_mnt(component.ndsh)}', danger: true),
            _row('ХХОАТ', '-${_mnt(component.hhoat)}', danger: true),
          ],
          if (component.shop != 0) _row('Дэлгүүр', '-${_mnt(component.shop)}', danger: true),
          if (component.deduction != 0)
            _row('Суутгал', '-${_mnt(component.deduction)}', danger: true),
          _row('Олгох дүн', _mnt(component.netPay), strong: true),
          _row(
            'Урьдчилгаа',
            _mnt(component.advanceSalary),
            highlight: highlightAdvance,
          ),
          _row(
            'Сүүл цалин',
            _mnt(component.remainingSalary),
            highlight: !highlightAdvance,
          ),
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: AppTheme.cardDecoration(radius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool danger = false,
    bool strong = false,
    bool highlight = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? AppTheme.neon.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: highlight || strong ? FontWeight.w800 : FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: danger
                  ? const Color(0xFFED085B)
                  : highlight
                      ? AppTheme.neon
                      : AppTheme.darkText,
            ),
          ),
        ],
      ),
    );
  }
}
