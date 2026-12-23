import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';

String? fuelEmployeeIdOf(Map<String, dynamic> row) {
  final id = row['id'];
  if (id == null) return null;
  final s = id.toString();
  return s.isEmpty ? null : s;
}

String fuelEmployeeLabelOf(Map<String, dynamic> row) {
  final last = (row['lastName'] ?? row['last_name'] ?? '').toString();
  final first = (row['firstName'] ?? row['first_name'] ?? '').toString();
  final full = '$last $first'.trim();
  if (full.isNotEmpty) {
    final code = (row['code'] ?? '').toString().trim();
    return code.isEmpty ? full : '$full ($code)';
  }
  return (row['username'] ?? row['code'] ?? row['fullName'] ?? 'Ажилтан')
      .toString();
}

String? fuelEmployeeLabelById(
  List<Map<String, dynamic>> employees,
  String? id,
) {
  if (id == null) return null;
  for (final e in employees) {
    if (fuelEmployeeIdOf(e) == id) return fuelEmployeeLabelOf(e);
  }
  return null;
}

/// Tappable field that opens a searchable employee bottom sheet.
class FuelEmployeePicker extends StatelessWidget {
  final List<Map<String, dynamic>> employees;
  final String? value;
  final String hint;
  final String emptyText;
  final String searchHint;
  final ValueChanged<String> onChanged;

  const FuelEmployeePicker({
    super.key,
    required this.employees,
    required this.value,
    required this.onChanged,
    this.hint = 'Ажилтан сонгох…',
    this.emptyText = 'Ажилтан олдсонгүй',
    this.searchHint = 'Нэр, код хайх…',
  });

  Future<void> _open(BuildContext context) async {
    final selectedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => FuelEmployeeSearchSheet(
        employees: employees,
        searchHint: searchHint,
      ),
    );
    if (selectedId == null) return;
    onChanged(selectedId);
  }

  @override
  Widget build(BuildContext context) {
    final label = fuelEmployeeLabelById(employees, value);
    final empty = employees.isEmpty;
    return InkWell(
      onTap: empty ? null : () => _open(context),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: AppTheme.inputDecoration(hint: ''),
        child: Row(
          children: [
            Expanded(
              child: Text(
                empty ? emptyText : (label ?? hint),
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: label != null ? FontWeight.w700 : FontWeight.w500,
                  color: label != null ? AppTheme.darkText : AppTheme.mutedText,
                ),
              ),
            ),
            Icon(Icons.search, size: 20, color: AppTheme.mutedText),
          ],
        ),
      ),
    );
  }
}

class FuelEmployeeSearchSheet extends StatefulWidget {
  const FuelEmployeeSearchSheet({
    super.key,
    required this.employees,
    this.searchHint = 'Нэр, код хайх…',
  });

  final List<Map<String, dynamic>> employees;
  final String searchHint;

  @override
  State<FuelEmployeeSearchSheet> createState() =>
      _FuelEmployeeSearchSheetState();
}

class _FuelEmployeeSearchSheetState extends State<FuelEmployeeSearchSheet> {
  final _query = TextEditingController();
  late List<Map<String, dynamic>> _rows;

  @override
  void initState() {
    super.initState();
    _rows = List.of(widget.employees);
    _query.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _query.removeListener(_applyFilter);
    _query.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final q = _query.text.trim().toLowerCase();
    setState(() {
      _rows = q.isEmpty
          ? List.of(widget.employees)
          : widget.employees.where((e) {
              return fuelEmployeeLabelOf(e).toLowerCase().contains(q);
            }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: TextField(
                controller: _query,
                autofocus: true,
                decoration: AppTheme.inputDecoration(
                  hint: widget.searchHint,
                ).copyWith(
                  prefixIcon: Icon(Icons.search, color: AppTheme.mutedText),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(Icons.clear, color: AppTheme.mutedText),
                          onPressed: () => _query.clear(),
                        ),
                ),
              ),
            ),
            Expanded(
              child: _rows.isEmpty
                  ? Center(
                      child: Text(
                        'Олдсонгүй',
                        style: GoogleFonts.nunito(color: AppTheme.mutedText),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: AppTheme.borderColor,
                      ),
                      itemBuilder: (context, i) {
                        final e = _rows[i];
                        final id = fuelEmployeeIdOf(e);
                        return ListTile(
                          title: Text(
                            fuelEmployeeLabelOf(e),
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkText,
                            ),
                          ),
                          onTap: id == null
                              ? null
                              : () => Navigator.pop(context, id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
