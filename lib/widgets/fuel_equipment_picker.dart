import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import 'empty_state.dart';
import 'form_fields.dart';

String? fuelEquipmentIdOf(Map<String, dynamic> row) {
  final id = row['id'];
  if (id == null) return null;
  final s = id.toString();
  return s.isEmpty ? null : s;
}

/// haul = `/equipment`, other = `/other`.
String fuelEquipmentFleetKindOf(Map<String, dynamic> row) {
  final raw = (row['fleetKind'] ?? row['fleet_kind'] ?? 'haul')
      .toString()
      .trim()
      .toLowerCase();
  return raw == 'other' ? 'other' : 'haul';
}

String fuelEquipmentFleetLabelOf(Map<String, dynamic> row) {
  return fuelEquipmentFleetKindOf(row) == 'other' ? 'Бусад' : 'Техник';
}

String fuelEquipmentPlateOf(Map<String, dynamic> row) {
  final plate =
      (row['plateNumber'] ??
              row['plate_number'] ??
              row['registration_number'] ??
              '')
          .toString()
          .trim();
  return plate.isNotEmpty ? plate : 'Дугааргүй';
}

Map<String, dynamic>? fuelLatestIntakeOf(Map<String, dynamic> row) {
  final raw = row['latestIntake'] ?? row['latest_intake'];
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return null;
}

String _formatLatestIntakeDate(dynamic raw) {
  if (raw == null) return '';
  DateTime? dt;
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.length >= 10) {
      dt = DateTime.tryParse(trimmed.substring(0, 10));
    }
    dt ??= DateTime.tryParse(trimmed);
  }
  if (dt == null) return '';
  return DateFormat('dd/MM/yyyy').format(dt.toLocal());
}

num? _latestIntakeQuantity(Map<String, dynamic>? intake) {
  if (intake == null) return null;
  final raw = intake['quantity'];
  if (raw is num) return raw;
  if (raw is String) return num.tryParse(raw);
  return null;
}

/// Plate, optionally with latest station intake: `0335ӨМЕ (400 л, 14/08/2026)`.
String fuelEquipmentDisplayLabel(
  Map<String, dynamic> row, {
  bool withLatestIntake = false,
  bool withFleetKind = false,
}) {
  final plate = fuelEquipmentPlateOf(row);
  var label = plate;
  if (withLatestIntake) {
    final intake = fuelLatestIntakeOf(row);
    final qty = _latestIntakeQuantity(intake);
    final date = _formatLatestIntakeDate(
      intake?['intakeDate'] ?? intake?['intake_date'],
    );
    if (qty != null && date.isNotEmpty) {
      final qtyLabel = qty % 1 == 0 ? qty.toInt().toString() : qty.toString();
      label = '$plate ($qtyLabel л, $date)';
    }
  }
  if (withFleetKind && fuelEquipmentFleetKindOf(row) == 'other') {
    return '$label · Бусад';
  }
  return label;
}

bool fuelEquipmentIssueBlocked(Map<String, dynamic> row) {
  return row['fuelIssueBlocked'] == true;
}

String? fuelEquipmentIssueBlockReason(Map<String, dynamic> row) {
  if (!fuelEquipmentIssueBlocked(row)) return null;
  final reason = row['fuelIssueBlockReason']?.toString().trim();
  if (reason != null && reason.isNotEmpty) return reason;
  return 'Төслийн тээврийн рейс дуусгана уу';
}

String? fuelEquipmentLabelById(
  List<Map<String, dynamic>> equipment,
  String? id, {
  bool withLatestIntake = false,
}) {
  if (id == null) return null;
  for (final e in equipment) {
    if (fuelEquipmentIdOf(e) == id) {
      return fuelEquipmentDisplayLabel(
        e,
        withLatestIntake: withLatestIntake,
        withFleetKind: true,
      );
    }
  }
  return null;
}

/// Tappable field that opens a searchable plate-number bottom sheet.
class FuelEquipmentPicker extends StatelessWidget {
  final List<Map<String, dynamic>> equipment;
  final String? value;
  final String hint;
  final ValueChanged<String> onChanged;
  /// When true, shows latest `Түлш авалт` qty + date beside plate (giving vehicle).
  final bool includeLatestIntake;
  /// When true, equipment flagged by API as blocked for fuel issue cannot be selected.
  final bool respectFuelIssueGate;

  const FuelEquipmentPicker({
    super.key,
    required this.equipment,
    required this.value,
    required this.onChanged,
    this.hint = 'Улсын дугаараар хайх…',
    this.includeLatestIntake = false,
    this.respectFuelIssueGate = false,
  });

  Future<void> _open(BuildContext context) async {
    final selectedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => FuelEquipmentSearchSheet(
        equipment: equipment,
        includeLatestIntake: includeLatestIntake,
        respectFuelIssueGate: respectFuelIssueGate,
      ),
    );
    if (selectedId == null) return;
    onChanged(selectedId);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final label = fuelEquipmentLabelById(
      equipment,
      value,
      withLatestIntake: includeLatestIntake,
    );
    final empty = equipment.isEmpty;
    return PickerField(
      value: empty ? null : label,
      hint: empty ? 'Техник олдсонгүй' : hint,
      icon: Icons.search,
      onTap: empty ? null : () => _open(context),
    );
  }
}

/// Bottom sheet: search equipment by plate number.
class FuelEquipmentSearchSheet extends StatefulWidget {
  const FuelEquipmentSearchSheet({
    super.key,
    required this.equipment,
    this.includeLatestIntake = false,
    this.respectFuelIssueGate = false,
  });

  final List<Map<String, dynamic>> equipment;
  final bool includeLatestIntake;
  final bool respectFuelIssueGate;

  @override
  State<FuelEquipmentSearchSheet> createState() =>
      _FuelEquipmentSearchSheetState();
}

class _SheetRow {
  const _SheetRow.header(this.header) : equipment = null;
  const _SheetRow.item(this.equipment) : header = null;

  final String? header;
  final Map<String, dynamic>? equipment;
  bool get isHeader => header != null;
}

class _FuelEquipmentSearchSheetState extends State<FuelEquipmentSearchSheet> {
  final _query = TextEditingController();
  late List<_SheetRow> _rows;

  @override
  void initState() {
    super.initState();
    _rows = _groupRows(widget.equipment);
    _query.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _query.removeListener(_applyFilter);
    _query.dispose();
    super.dispose();
  }

  List<_SheetRow> _groupRows(List<Map<String, dynamic>> source) {
    final haul = <Map<String, dynamic>>[];
    final other = <Map<String, dynamic>>[];
    for (final e in source) {
      if (fuelEquipmentFleetKindOf(e) == 'other') {
        other.add(e);
      } else {
        haul.add(e);
      }
    }
    final showHeaders = haul.isNotEmpty && other.isNotEmpty;
    return [
      if (showHeaders && haul.isNotEmpty) const _SheetRow.header('Техник'),
      ...haul.map(_SheetRow.item),
      if (showHeaders && other.isNotEmpty) const _SheetRow.header('Бусад'),
      ...other.map(_SheetRow.item),
    ];
  }

  void _applyFilter() {
    final q = _query.text.trim().toLowerCase();
    final matched = q.isEmpty
        ? List.of(widget.equipment)
        : widget.equipment.where((e) {
            final plate = fuelEquipmentPlateOf(e).toLowerCase();
            final fleet = fuelEquipmentFleetLabelOf(e).toLowerCase();
            return plate.contains(q) || fleet.contains(q);
          }).toList();
    setState(() => _rows = _groupRows(matched));
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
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
                color: AppTheme.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: TextField(
                controller: _query,
                autofocus: true,
                style: appInputTextStyle,
                decoration: appInputDecoration(
                  hint: 'Улсын дугаар хайх…',
                  prefixIcon: Icon(Icons.search, color: AppTheme.muted),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Арилгах',
                          icon: Icon(Icons.clear, color: AppTheme.muted),
                          onPressed: () => _query.clear(),
                        ),
                ),
              ),
            ),
            Expanded(
              child: _rows.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Олдсонгүй',
                    )
                  : ListView.separated(
                      itemCount: _rows.length,
                      separatorBuilder: (context, i) {
                        if (_rows[i].isHeader ||
                            (i + 1 < _rows.length && _rows[i + 1].isHeader)) {
                          return const SizedBox.shrink();
                        }
                        return Divider(
                          height: 1,
                          indent: 20,
                          endIndent: 20,
                          color: AppTheme.line,
                        );
                      },
                      itemBuilder: (context, i) {
                        final row = _rows[i];
                        if (row.isHeader) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                            child: Text(
                              row.header!,
                              style: GoogleFonts.onest(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.muted,
                              ),
                            ),
                          );
                        }
                        final e = row.equipment!;
                        final id = fuelEquipmentIdOf(e);
                        final label = fuelEquipmentDisplayLabel(
                          e,
                          withLatestIntake: widget.includeLatestIntake,
                        );
                        final blocked = widget.respectFuelIssueGate &&
                            fuelEquipmentIssueBlocked(e);
                        final blockReason = blocked
                            ? fuelEquipmentIssueBlockReason(e)
                            : null;
                        final fleet = fuelEquipmentFleetLabelOf(e);
                        return ListTile(
                          minTileHeight: 60,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          title: Text(
                            label,
                            style: GoogleFonts.onest(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: blocked
                                  ? AppTheme.muted
                                  : AppTheme.text,
                            ),
                          ),
                          subtitle: Text(
                            [
                              fleet,
                              if (blockReason != null) blockReason,
                            ].join(' · '),
                            style: GoogleFonts.onest(
                              fontSize: 14,
                              color: blockReason != null
                                  ? AppTheme.late
                                  : AppTheme.muted,
                            ),
                          ),
                          enabled: !blocked,
                          onTap: id == null || blocked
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
