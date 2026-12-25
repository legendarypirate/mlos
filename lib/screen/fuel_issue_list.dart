import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/empty_state.dart';
import '../widgets/form_fields.dart';
import '../widgets/fuel_employee_picker.dart';
import '../widgets/main_button.dart';
import '../widgets/status_text.dart';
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
    showAppSnack(context, 'Падааны мэдээлэл хадгалагдлаа', ok: true);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Олголтууд', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                style: appInputTextStyle,
                decoration: appInputDecoration(
                  hint: 'Улсын дугаар, олголтын дугаар…',
                  prefixIcon: Icon(Icons.search, color: AppTheme.muted),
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
      return ErrorRetry(message: _error!, onRetry: _load);
    }
    if (_issues.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: const [
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Олголт олдсонгүй',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _issues.length,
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openPadan(issue),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            plate,
                            style: GoogleFonts.onest(
                              fontSize: 18,
                              height: 24 / 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _formatQty(issue['quantity']),
                          style: GoogleFonts.onest(
                            fontSize: 18,
                            height: 24 / 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.accent,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        '${issue['number'] ?? ''}',
                        'Олгосон: ${_formatDay(issue['issueDate'])}',
                        if (driver != null) driver,
                      ].join(' · '),
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        height: 19 / 14,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    StatusText(
                      hasPadan
                          ? 'Падаан: ${_formatDay(issue['padanDate'])}'
                              '${receiver != null ? ' · $receiver' : ''}'
                          : 'Падаан бүртгээгүй',
                      tone: hasPadan ? StatusTone.ok : StatusTone.muted,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Падааны мэдээлэл',
                onPressed: () => _openPadan(issue),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  Icons.receipt_long_outlined,
                  color: hasPadan ? AppTheme.accent : AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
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
      helpText: 'Падаан хүлээж авсан огноо',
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
      showAppSnack(context, resolveApiError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final equipment = widget.issue['equipment'];
    final plate =
        equipment is Map ? '${equipment['plateNumber'] ?? ''}' : '';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Падааны мэдээлэл',
                style: GoogleFonts.onest(
                  fontSize: 19,
                  height: 26 / 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              Text(
                '${widget.issue['number'] ?? ''} · $plate',
                style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
              ),
              const SizedBox(height: 18),
              LabeledField(
                label: 'Падаан хүлээж авсан огноо *',
                child: PickerField(
                  value: DateFormat('yyyy-MM-dd').format(_date),
                  hint: '',
                  icon: Icons.calendar_today_outlined,
                  onTap: _saving ? null : _pickDate,
                ),
              ),
              const SizedBox(height: 18),
              LabeledField(
                label: 'Падаан хүлээн авсан хүний нэр',
                child: FuelEmployeePicker(
                  employees: widget.employees,
                  value: _receiverId,
                  onChanged: (id) => setState(() => _receiverId = id),
                ),
              ),
              const SizedBox(height: 24),
              MainButton(
                label: 'Хадгалах',
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
