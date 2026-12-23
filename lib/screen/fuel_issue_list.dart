import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/fuel_employee_picker.dart';
import '../widgets/screen_header.dart';

DateTime? _parseDay(dynamic raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  if (s.length < 10) return null;
  return DateTime.tryParse(s.substring(0, 10));
}

String _formatDay(dynamic raw) {
  final d = _parseDay(raw);
  return d == null ? '—' : DateFormat('yyyy-MM-dd').format(d);
}

String _formatQty(dynamic raw) {
  final n = raw is num ? raw : num.tryParse('${raw ?? ''}');
  if (n == null) return '—';
  return n % 1 == 0 ? '${n.toInt()} л' : '$n л';
}

String? _employeeName(dynamic raw) {
  if (raw is! Map) return null;
  final name = '${raw['lastName'] ?? ''} ${raw['firstName'] ?? ''}'.trim();
  return name.isEmpty ? null : name;
}

/// Recent fuel issues; padan info (date + receiver) is filled in after the trip.
class FuelIssueListScreen extends StatefulWidget {
  const FuelIssueListScreen({super.key});

  @override
  State<FuelIssueListScreen> createState() => _FuelIssueListScreenState();
}

class _FuelIssueListScreenState extends State<FuelIssueListScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _issues = [];
  List<Map<String, dynamic>> _employees = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        FuelService.listIssues(search: _search.text),
        if (_employees.isEmpty) FuelService.users(),
      ]);
      if (!mounted) return;
      setState(() {
        _issues = results[0];
        if (results.length > 1) _employees = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = resolveApiError(e, fallback: 'Жагсаалт ачаалахад алдаа гарлаа');
        _loading = false;
      });
    }
  }

  Future<void> _openPadan(Map<String, dynamic> issue) async {
    final updated = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => _PadanSheet(issue: issue, employees: _employees),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _issues = [
        for (final row in _issues)
          row['id'] == updated['id'] ? {...row, ...updated} : row,
      ];
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Падааны мэдээлэл хадгалагдлаа')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'ОЛГОЛТУУД', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: AppTheme.inputDecoration(
                  hint: 'Улсын дугаар, олголтын дугаар…',
                ).copyWith(
                  prefixIcon: Icon(Icons.search, color: AppTheme.mutedText),
                ),
              ),
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: GoogleFonts.nunito(color: AppTheme.mutedText)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Дахин оролдох')),
          ],
        ),
      );
    }
    if (_issues.isEmpty) {
      return Center(
        child: Text(
          'Олголт олдсонгүй',
          style: GoogleFonts.nunito(color: AppTheme.mutedText),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _issues.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _issueCard(_issues[i]),
      ),
    );
  }

  Widget _issueCard(Map<String, dynamic> issue) {
    final equipment = issue['equipment'];
    final plate =
        equipment is Map ? '${equipment['plateNumber'] ?? '—'}' : '—';
    final driver = _employeeName(issue['driver']);
    final receiver = _employeeName(issue['padanReceivedBy']);
    final hasPadan = issue['padanDate'] != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$plate · ${_formatQty(issue['quantity'])}',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    '${issue['number'] ?? ''}',
                    'Олгосон: ${_formatDay(issue['issueDate'])}',
                    if (driver != null) driver,
                  ].join(' · '),
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: AppTheme.mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasPadan
                      ? 'Падаан: ${_formatDay(issue['padanDate'])}'
                          '${receiver != null ? ' · $receiver' : ''}'
                      : 'Падаан бүртгээгүй',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: hasPadan ? AppTheme.neon : AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Падааны мэдээлэл',
            onPressed: () => _openPadan(issue),
            icon: Icon(
              Icons.receipt_long_outlined,
              color: hasPadan ? AppTheme.neon : AppTheme.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _PadanSheet extends StatefulWidget {
  const _PadanSheet({required this.issue, required this.employees});

  final Map<String, dynamic> issue;
  final List<Map<String, dynamic>> employees;

  @override
  State<_PadanSheet> createState() => _PadanSheetState();
}

class _PadanSheetState extends State<_PadanSheet> {
  late DateTime _date;
  String? _receiverId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _date = _parseDay(widget.issue['padanDate']) ?? DateTime.now();
    _receiverId = widget.issue['padanReceivedById']?.toString();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'ПАДААН ХҮЛЭЭЖ АВСАН ОГНОО',
    );
    if (picked == null || !mounted) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = await FuelService.updateIssuePadan(
        widget.issue['id'].toString(),
        padanDate: DateFormat('yyyy-MM-dd').format(_date),
        padanReceivedById: _receiverId,
      );
      if (mounted) Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resolveApiError(e))),
      );
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkText,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final equipment = widget.issue['equipment'];
    final plate =
        equipment is Map ? '${equipment['plateNumber'] ?? ''}' : '';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Падааны мэдээлэл',
              style: GoogleFonts.nunito(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),
            Text(
              '${widget.issue['number'] ?? ''} · $plate',
              style: GoogleFonts.nunito(fontSize: 12, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 16),
            _label('Падаан хүлээж авсан огноо *'),
            InkWell(
              onTap: _saving ? null : _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: AppTheme.inputDecoration(hint: ''),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat('yyyy-MM-dd').format(_date),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 20,
                      color: AppTheme.mutedText,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _label('Падаан хүлээн авсан хүний нэр'),
            FuelEmployeePicker(
              employees: widget.employees,
              value: _receiverId,
              onChanged: (id) => setState(() => _receiverId = id),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: AppTheme.primaryButtonStyle,
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'ХАДГАЛАХ',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: AppTheme.onNeon,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
