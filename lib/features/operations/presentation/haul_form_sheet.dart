import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';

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
    backgroundColor: AppTheme.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
        Text(
          parts.length > 1
              ? 'Чингэлэгийн дугаар (${parts.length})'
              : 'Чингэлэгийн дугаар',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            color: AppTheme.mutedText,
          ),
        ),
        const SizedBox(height: 8),
        ...parts.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    '${entry.key + 1}.',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.value,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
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
          style: GoogleFonts.nunito(fontSize: 12, color: AppTheme.mutedText),
        ),
      ],
    );
  }

  Widget _containerNosSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Чингэлэгийн дугаар',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            color: AppTheme.mutedText,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _containerNos.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _containerNos[i],
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Чингэлэгийн дугаар',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (_containerNos.length > 1) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Tooltip(
                    message: 'Чингэлэгийн дугаар хасах',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _saving ? null : () => _removeContainerNo(i),
                        borderRadius: BorderRadius.circular(12),
                        child: Ink(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFED085B).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFED085B).withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(
                            Icons.delete_rounded,
                            color: _saving
                                ? const Color(0xFFED085B).withValues(alpha: 0.4)
                                : const Color(0xFFED085B),
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed:
                _saving || _containerNos.length >= _kHaulContainerNoMax
                    ? null
                    : _addContainerNo,
            icon: const Icon(Icons.add, size: 18),
            label: Text(
              'Чингэлэг нэмэх',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.neon,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.vehicle.plateNumber} · ${equipmentKindLabel(widget.vehicle.kind)}',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AppTheme.mutedText,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value:
                  widget.employees.any((e) => e.employeeId == _driverId)
                      ? _driverId
                      : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: _driverOptional ? 'Жолооч' : 'Жолооч *',
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final row in widget.employees)
                  DropdownMenuItem(
                    value: row.employeeId,
                    child: Text(
                      row.code == null ? row.name : '${row.name} (${row.code})',
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _driverId = value),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                widget.mode == HaulFormMode.unload
                    ? 'Буулгасан огноо'
                    : widget.mode == HaulFormMode.empty
                    ? 'Хоосон чингэлэг ачсан огноо'
                    : 'Ачсан огноо',
              ),
              subtitle: Text(_ymd(_date)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            if (widget.mode != HaulFormMode.empty) ...[
              TextField(
                controller: _volume,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText:
                      widget.mode == HaulFormMode.unload
                          ? 'Буулгасан хэмжээ (тн) *'
                          : 'Ачсан хэмжээ (тн) *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (widget.mode == HaulFormMode.unload) ...[
              if (_tripContainerNo != null) ...[
                _containerNosReadOnly(),
                const SizedBox(height: 10),
              ],
            ] else if (widget.mode == HaulFormMode.empty) ...[
              _containerNosSection(),
              const SizedBox(height: 10),
            ] else ...[
              _containerLocked
                  ? _containerNosReadOnly()
                  : _containerNosSection(),
              const SizedBox(height: 10),
            ],
            if (widget.mode == HaulFormMode.load) ...[
              TextField(
                controller: _contractNo,
                decoration: const InputDecoration(
                  labelText: 'Гэрээний дугаар',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_isLong &&
                widget.mode != HaulFormMode.unload &&
                !_containerLocked) ...[
              TextField(
                controller: _tare,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Хоосон жин (кг)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_isLong && widget.mode == HaulFormMode.load) ...[
              TextField(
                controller: _containerWeight,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Чингэлэгтийн нийт жин (кг)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (widget.mode == HaulFormMode.unload)
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Тайлбар',
                  border: OutlineInputBorder(),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Хадгалж байна…' : _title),
            ),
          ],
        ),
      ),
    );
  }
}
