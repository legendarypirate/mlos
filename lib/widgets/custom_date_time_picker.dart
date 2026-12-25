import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import 'main_button.dart';

String _pad2(int n) => n.toString().padLeft(2, '0');

String _formatPreview(DateTime dt) =>
    '${dt.year}-${_pad2(dt.month)}-${_pad2(dt.day)} ${_pad2(dt.hour)}:${_pad2(dt.minute)}';

/// Shows a branded bottom-sheet date + time picker (no Material/Cupertino defaults).
Future<DateTime?> showCustomDateTimePicker({
  required BuildContext context,
  required String title,
  DateTime? initial,
  DateTime? minDate,
  DateTime? maxDate,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CustomDateTimeSheet(
      title: title,
      initial: initial ?? DateTime.now(),
      minDate: minDate ?? DateTime.now().subtract(const Duration(days: 30)),
      maxDate: maxDate ?? DateTime.now().add(const Duration(days: 365)),
    ),
  );
}

class _CustomDateTimeSheet extends StatefulWidget {
  final String title;
  final DateTime initial;
  final DateTime minDate;
  final DateTime maxDate;

  const _CustomDateTimeSheet({
    required this.title,
    required this.initial,
    required this.minDate,
    required this.maxDate,
  });

  @override
  State<_CustomDateTimeSheet> createState() => _CustomDateTimeSheetState();
}

class _CustomDateTimeSheetState extends State<_CustomDateTimeSheet> {
  static const _weekdays = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
  static const _months = [
    '',
    '1-р сар',
    '2-р сар',
    '3-р сар',
    '4-р сар',
    '5-р сар',
    '6-р сар',
    '7-р сар',
    '8-р сар',
    '9-р сар',
    '10-р сар',
    '11-р сар',
    '12-р сар',
  ];

  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  late int _hour;
  late int _minute;

  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minuteCtrl;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(widget.initial.year, widget.initial.month, widget.initial.day);
    _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    _hour = widget.initial.hour;
    _minute = widget.initial.minute;
    _hourCtrl = FixedExtentScrollController(initialItem: _hour);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  DateTime get _minDay => DateTime(widget.minDate.year, widget.minDate.month, widget.minDate.day);
  DateTime get _maxDay => DateTime(widget.maxDate.year, widget.maxDate.month, widget.maxDate.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isDisabled(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return d.isBefore(_minDay) || d.isAfter(_maxDay);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  List<DateTime?> _buildCalendarDays() {
    final first = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final startWeekday = (first.weekday - 1) % 7; // Monday-first

    final cells = <DateTime?>[];
    for (var i = 0; i < startWeekday; i++) {
      cells.add(null);
    }
    for (var d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(_visibleMonth.year, _visibleMonth.month, d));
    }
    return cells;
  }

  void _confirm() {
    final result = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _hour,
      _minute,
    );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final monthLabel = '${_visibleMonth.year} оны ${_months[_visibleMonth.month]}';
    final days = _buildCalendarDays();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.controlBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: GoogleFonts.onest(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatPreview(
                              DateTime(
                                _selectedDate.year,
                                _selectedDate.month,
                                _selectedDate.day,
                                _hour,
                                _minute,
                              ),
                            ),
                            style: GoogleFonts.onest(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.text,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Хаах',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: AppTheme.text),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _roundIconBtn(Icons.chevron_left_rounded, 'Өмнөх сар', () => _shiftMonth(-1)),
                                Text(
                                  monthLabel,
                                  style: GoogleFonts.onest(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.text,
                                  ),
                                ),
                                _roundIconBtn(Icons.chevron_right_rounded, 'Дараагийн сар', () => _shiftMonth(1)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: _weekdays
                                  .map(
                                    (w) => Expanded(
                                      child: Center(
                                        child: Text(
                                          w,
                                          style: GoogleFonts.onest(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 8),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 6,
                              ),
                              itemCount: days.length,
                              itemBuilder: (context, index) {
                                final day = days[index];
                                if (day == null) return const SizedBox.shrink();

                                final disabled = _isDisabled(day);
                                final selected = _isSameDay(day, _selectedDate);
                                final isToday = _isSameDay(day, DateTime.now());

                                return GestureDetector(
                                  onTap: disabled
                                      ? null
                                      : () => setState(() => _selectedDate = day),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppTheme.accentFill
                                          : isToday
                                              ? AppTheme.tint
                                              : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      border: isToday && !selected
                                          ? Border.all(color: AppTheme.accent, width: 1.5)
                                          : null,
                                    ),
                                    child: Text(
                                      '${day.day}',
                                      style: GoogleFonts.onest(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: disabled
                                            ? AppTheme.controlBorder
                                            : selected
                                                ? AppTheme.onAccent
                                                : AppTheme.text,
                                        decoration: disabled ? TextDecoration.lineThrough : null,
                                        decorationColor: AppTheme.controlBorder,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: AppTheme.line)),
                        ),
                        child: Row(
                          children: [
                            Expanded(child: _timeWheel(label: 'Цаг', controller: _hourCtrl, max: 23, onChanged: (v) => _hour = v)),
                            Container(width: 1, height: 120, color: AppTheme.line),
                            Expanded(child: _timeWheel(label: 'Минут', controller: _minuteCtrl, max: 59, onChanged: (v) => _minute = v)),
                          ],
                        ),
                      ),
                    ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: 'Болих',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: MainButton(label: 'Сонгох', onPressed: _confirm),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundIconBtn(IconData icon, String tooltip, VoidCallback onTap) {
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      onPressed: onTap,
      icon: Icon(icon, color: AppTheme.text, size: 28),
    );
  }
  Widget _timeWheel({
    required String label,
    required FixedExtentScrollController controller,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.onest(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              ListWheelScrollView.useDelegate(
                controller: controller,
                itemExtent: 44,
                diameterRatio: 1.4,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: onChanged,
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: max + 1,
                  builder: (context, index) {
                    final selected = index == controller.selectedItem;
                    return Center(
                      child: Text(
                        index.toString().padLeft(2, '0'),
                        style: GoogleFonts.onest(
                          fontSize: selected ? 22 : 16,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          color: selected ? AppTheme.text : AppTheme.muted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
