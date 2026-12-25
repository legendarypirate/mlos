import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
import 'package:skyradio/widgets/segmented_tabs.dart';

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
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Миний цалин', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: _buildMonthBar(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
              child: SegmentedTabs<String>(
                segments: const [
                  ('advance', 'Урьдчилгаа'),
                  ('remaining', 'Сүүл цалин'),
                ],
                selected: _payoutMode,
                onChanged: _setPayoutMode,
              ),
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
            salaryMonthTitle(_month),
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
    if (_loading && _detail == null) {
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

    if (_error != null && _detail == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
        children: [ErrorRetry(message: _error!, onRetry: _load)],
      );
    }

    final detail = _detail!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        // The net amount: the biggest number on the page.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: AppTheme.tint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                detail.payoutLabel,
                style: GoogleFonts.onest(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _mnt(detail.payoutAmount),
                  maxLines: 1,
                  style: GoogleFonts.onest(
                    fontSize: 36,
                    height: 44 / 36,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if ((detail.departmentName ?? '').isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  detail.departmentName!,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        _section(
          title: 'Ажилласан',
          children: [
            _row('Ажиллах', _days(detail.expectedDays)),
            _row('Тооцох', _days(detail.billableDays)),
            _row('Илүү', _days(detail.overtimeDays)),
            _row('Тасалсан', _days(detail.absentDays)),
          ],
        ),
        _componentSection(detail.primary, detail.isAdvance),
        if (detail.other != null)
          _componentSection(detail.other!, detail.isAdvance),
        if (detail.note.trim().isNotEmpty)
          _section(
            title: 'Тэмдэглэл',
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  detail.note,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 23 / 16,
                    color: AppTheme.text,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _componentSection(EmployeeSalaryComponent component, bool highlightAdvance) {
    return _section(
      title: component.typeLabel,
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
    );
  }

  Widget _section({required String title, required List<Widget> children}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title),
          const SizedBox(height: 4),
          ...children,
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
    final bold = highlight || strong;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: EdgeInsets.symmetric(horizontal: highlight ? 12 : 0, vertical: 10),
      decoration: highlight
          ? BoxDecoration(
              color: AppTheme.segmentBg,
              borderRadius: BorderRadius.circular(12),
            )
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.line)),
            ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.onest(
                fontSize: 16,
                height: 22 / 16,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: bold ? AppTheme.text : AppTheme.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: GoogleFonts.onest(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: danger ? AppTheme.danger : AppTheme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
