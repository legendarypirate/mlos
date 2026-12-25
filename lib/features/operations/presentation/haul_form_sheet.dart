import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';

import '../data/operations_models.dart';
import '../data/operations_repository.dart';

enum HaulFormMode { empty, load, unload }

Future<bool> showHaulFormSheet({
  required BuildContext context,
  required String projectId,
  required OpsHaulSummary vehicle,
  required HaulFormMode mode,
  required List<OpsEmployee> employees,
  String? projectType,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _HaulFormSheet(
      projectId: projectId,
      vehicle: vehicle,
      mode: mode,
      employees: employees,
      projectType: projectType,
    ),
  );
  return result == true;
}

class _HaulFormSheet extends StatefulWidget {
  const _HaulFormSheet({
    required this.projectId,
    required this.vehicle,
    required this.mode,
    required this.employees,
    this.projectType,
  });

  final String projectId;
  final OpsHaulSummary vehicle;
  final HaulFormMode mode;
  final List<OpsEmployee> employees;
  final String? projectType;

  @override
  State<_HaulFormSheet> createState() => _HaulFormSheetState();
}

const _kHaulContainerNoMax = 10;
const _kHaulContainerNoLen = 64;

List<String> _splitContainerNos(String? value) {
  if (value == null || value.trim().isEmpty) return [''];
  final parts = value
      .split(RegExp(r'[,;\n]+'))
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  return parts.isEmpty ? [''] : parts;
}

String _joinContainerNos(Iterable<TextEditingController> controllers) {
  return controllers
      .map((c) => c.text.trim())
      .where((part) => part.isNotEmpty)
      .join(', ');
}

class _HaulFormSheetState extends State<_HaulFormSheet> {
  final _repo = const OperationsRepository();
  final _volume = TextEditingController();
  final _tare = TextEditingController();
  final _containerWeight = TextEditingController();
  final _containerNos = <TextEditingController>[];
  final _contractNo = TextEditingController();
  final _notes = TextEditingController();
  DateTime _date = DateTime.now();
  String? _driverId;
  bool _saving = false;
  String? _error;

  bool get _isLong =>
      usesEmptyContainerStep(widget.projectType, widget.vehicle.kind) ||
      _open?.status == 'empty';
  bool get _driverOptional =>
      widget.vehicle.equipmentType == 'SUBC' ||
      widget.vehicle.equipmentType == 'TUNJ';
  OpsHaul? get _open => widget.vehicle.openHaul;

  String? get _tripContainerNo {
    if (widget.mode == HaulFormMode.unload) {
      final open = _open?.containerNo?.trim();
      return open != null && open.isNotEmpty ? open : null;
    }
    final open = _open?.containerNo?.trim();
    if (open != null && open.isNotEmpty) return open;
    return null;
  }

  /// Already saved on empty / load — do not ask again (except on first entry).
  String? get _inheritedContainerNo {
    if (widget.mode == HaulFormMode.empty) return null;
    if (widget.mode == HaulFormMode.unload) return _tripContainerNo;
    final raw = _open?.containerNo?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  bool get _containerLocked => _inheritedContainerNo != null;

  String? get _readOnlyContainerNo => _inheritedContainerNo;

  String get _title {
    switch (widget.mode) {
      case HaulFormMode.empty:
        return 'Хоосон чингэлэг ачих';
      case HaulFormMode.load:
        return 'Ачих';
      case HaulFormMode.unload:
        return 'Буулгах';
    }
  }

  @override
  void initState() {
    super.initState();
    final last = widget.vehicle.lastHaul;
    _driverId = _open?.loadDriverId ?? last?.loadDriverId;
    if (_open?.tareWeightKg != null) {
      _tare.text = _trimNum(_open!.tareWeightKg!);
    }
    if (!_containerLocked) {
      for (final part in _splitContainerNos(_open?.containerNo)) {
        _containerNos.add(TextEditingController(text: part));
      }
      if (_containerNos.isEmpty) {
        _containerNos.add(TextEditingController());
      }
    }
    if (_open?.contractNo != null) _contractNo.text = _open!.contractNo!;
  }

  @override
  void dispose() {
    _volume.dispose();
    _tare.dispose();
    _containerWeight.dispose();
    for (final ctrl in _containerNos) {
      ctrl.dispose();
    }
    _contractNo.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _addContainerNo() {
    if (_containerNos.length >= _kHaulContainerNoMax) return;
    setState(() => _containerNos.add(TextEditingController()));
  }

  void _removeContainerNo(int index) {
    if (_containerNos.length <= 1) return;
    final removed = _containerNos.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  String _trimNum(num value) {
    final text = value.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  String _ymd(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  double? _num(TextEditingController ctrl) {
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return null;
    return double.tryParse(raw.replaceAll(',', '.'));
  }

  Future<void> _submit() async {
    if (_saving) return;
    final driverRequired = !_driverOptional;
    if (driverRequired && (_driverId == null || _driverId!.isEmpty)) {
      setState(() => _error = 'Жолооч сонгоно уу');
      return;
    }
    if (widget.mode != HaulFormMode.empty && _num(_volume) == null) {
      setState(() => _error = 'Хэмжээ оруулна уу');
      return;
    }
    if (widget.mode != HaulFormMode.unload && !_containerLocked) {
      final tooLong = _containerNos.any(
        (c) => c.text.trim().length > _kHaulContainerNoLen,
      );
      if (tooLong) {
        setState(() => _error = 'Чингэлэгийн дугаар хэт урт байна');
        return;
      }
    }
    if (widget.mode == HaulFormMode.load &&
        _contractNo.text.trim().length > 64) {
      setState(() => _error = 'Гэрээний дугаар хэт урт байна');
      return;
    }
    if (widget.mode == HaulFormMode.unload) {
      final loaded = _open?.loadedVolume ?? 0;
      final unloaded = _num(_volume) ?? 0;
      final diffKg = ((loaded - unloaded).abs() * 1000).round();
      if (diffKg > 500 && _notes.text.trim().isEmpty) {
        setState(
          () => _error =
              'Ачсан болон буулгасан жингийн зөрүү 0.5 тн-аас их тул тайлбар оруулна уу',
        );
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final driverId = _driverId;
      final containerNo = _containerLocked
          ? _inheritedContainerNo!
          : _joinContainerNos(_containerNos);
      if (widget.mode == HaulFormMode.empty) {
        await _repo.emptyLoad(widget.projectId, {
          'projectEquipmentId': widget.vehicle.projectEquipmentId,
          if (driverId != null) 'driverId': driverId,
          'loadedAt': _ymd(_date),
          if (_num(_tare) != null) 'tareWeightKg': _num(_tare),
          'containerNo': containerNo,
        });
      } else if (widget.mode == HaulFormMode.load) {
        await _repo.loadHaul(widget.projectId, {
          'projectEquipmentId': widget.vehicle.projectEquipmentId,
          if (driverId != null) 'driverId': driverId,
          'loadedAt': _ymd(_date),
          'loadedVolume': _num(_volume),
          if (_num(_tare) != null) 'tareWeightKg': _num(_tare),
          if (_num(_containerWeight) != null)
            'containerWeightKg': _num(_containerWeight),
          'containerNo': containerNo,
          'contractNo': _contractNo.text.trim(),
        });
      } else {
        final open = _open;
        if (open == null) throw ApiException('Нээлттэй ачилт олдсонгүй');
        await _repo.unloadHaul(widget.projectId, open.id, {
          if (driverId != null) 'driverId': driverId,
          'unloadedAt': _ymd(_date),
          'unloadedVolume': _num(_volume),
          if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
        });
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Алдаа гарлаа';
        _saving = false;
      });
    }
  }

  List<String> _listContainerNos(String? value) {
    if (value == null || value.trim().isEmpty) return const [];
    return value
        .split(RegExp(r'[,;\n]+'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  Widget _containerNosReadOnly() {
    final parts = _listContainerNos(_readOnlyContainerNo);
    if (parts.isEmpty) return const SizedBox.shrink();
    final isUnload = widget.mode == HaulFormMode.unload;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(
          parts.length > 1
              ? 'Чингэлэгийн дугаар (${parts.length})'
              : 'Чингэлэгийн дугаар',
        ),
        const SizedBox(height: 8),
        ...parts.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  child: Text(
                    '${entry.key + 1}.',
                    style: GoogleFonts.onest(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.value,
                    style: GoogleFonts.onest(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          isUnload
              ? 'Энэ рейсийн чингэлэг — зөвхөн харах.'
              : 'Өмнөх алхамд оруулсан — дахин оруулах шаардлагагүй.',
          style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
        ),
      ],
    );
  }

  Widget _containerNosSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Чингэлэгийн дугаар'),
        const SizedBox(height: 6),
        for (var i = 0; i < _containerNos.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _containerNos[i],
                  enabled: !_saving,
                  style: appInputTextStyle,
                  decoration: appInputDecoration(
                    hint: 'Чингэлэгийн дугаар',
                  ),
                ),
              ),
              if (_containerNos.length > 1) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: IconButton(
                    tooltip: 'Чингэлэгийн дугаар хасах',
                    onPressed: _saving ? null : () => _removeContainerNo(i),
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    color: AppTheme.danger,
                    icon: const Icon(Icons.delete_outline_rounded, size: 24),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.accent,
              minimumSize: const Size(0, 44),
            ),
            onPressed:
                _saving || _containerNos.length >= _kHaulContainerNoMax
                    ? null
                    : _addContainerNo,
            icon: const Icon(Icons.add, size: 20),
            label: Text(
              'Чингэлэг нэмэх',
              style: GoogleFonts.onest(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    const gap = SizedBox(height: 16);
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.controlBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.onest(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.vehicle.plateNumber} · ${equipmentKindLabel(widget.vehicle.kind)}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                    gap,
                    LabeledField(
                      label: _driverOptional ? 'Жолооч' : 'Жолооч *',
                      child: AppDropdown<String>(
                        value:
                            widget.employees.any((e) => e.employeeId == _driverId)
                                ? _driverId
                                : null,
                        hint: '',
                        items: [
                          for (final row in widget.employees)
                            DropdownMenuItem(
                              value: row.employeeId,
                              child: Text(
                                row.code == null
                                    ? row.name
                                    : '${row.name} (${row.code})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() => _driverId = value),
                      ),
                    ),
                    gap,
                    PickerField(
                      label: widget.mode == HaulFormMode.unload
                          ? 'Буулгасан огноо'
                          : widget.mode == HaulFormMode.empty
                          ? 'Хоосон чингэлэг ачсан огноо'
                          : 'Ачсан огноо',
                      value: _ymd(_date),
                      hint: '',
                      icon: Icons.calendar_today_outlined,
                      onTap: _pickDate,
                    ),
                    gap,
                    if (widget.mode != HaulFormMode.empty) ...[
                      LabeledField(
                        label: widget.mode == HaulFormMode.unload
                            ? 'Буулгасан хэмжээ (тн) *'
                            : 'Ачсан хэмжээ (тн) *',
                        child: BigNumberField(
                          controller: _volume,
                          hint: '0',
                          unit: 'тн',
                        ),
                      ),
                      gap,
                    ],
                    if (widget.mode == HaulFormMode.unload) ...[
                      if (_tripContainerNo != null) ...[
                        _containerNosReadOnly(),
                        gap,
                      ],
                    ] else if (widget.mode == HaulFormMode.empty) ...[
                      _containerNosSection(),
                      gap,
                    ] else ...[
                      _containerLocked
                          ? _containerNosReadOnly()
                          : _containerNosSection(),
                      gap,
                    ],
                    if (widget.mode == HaulFormMode.load) ...[
                      _field('Гэрээний дугаар', _contractNo),
                      gap,
                    ],
                    if (_isLong &&
                        widget.mode != HaulFormMode.unload &&
                        !_containerLocked) ...[
                      _field('Хоосон жин (кг)', _tare, number: true),
                      gap,
                    ],
                    if (_isLong && widget.mode == HaulFormMode.load) ...[
                      _field(
                        'Чингэлэгтийн нийт жин (кг)',
                        _containerWeight,
                        number: true,
                      ),
                      gap,
                    ],
                    if (widget.mode == HaulFormMode.unload)
                      _field('Тайлбар', _notes, maxLines: 3),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 20,
                            color: AppTheme.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _error!,
                              style: GoogleFonts.onest(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Main button fixed under the form.
            BottomActionBar(
              child: MainButton(
                label: _saving ? 'Хадгалж байна…' : _title,
                onPressed: _saving ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl, {
    bool number = false,
    int maxLines = 1,
  }) {
    return LabeledField(
      label: label,
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        style: appInputTextStyle,
        decoration: appInputDecoration(),
      ),
    );
  }
}
