import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/form_fields.dart';
import '../widgets/fuel_equipment_picker.dart';
import '../widgets/main_button.dart';
import 'fuel_silent_reload.dart';

const _fuelTypes = [
  {'value': 'diesel', 'label': 'Дизель'},
  {'value': 'a92', 'label': 'АИ-92'},
  {'value': 'a95', 'label': 'АИ-95'},
  {'value': 'a80', 'label': 'АИ-80'},
  {'value': 'gas', 'label': 'Газ'},
];

const _stations = [
  {'value': 'china', 'label': 'Хятад станц'},
  {'value': 'ub', 'label': 'УБ станц'},
];

/// Түлш авалт — purchase from Chinese or UB station onto a vehicle.
class FuelIntakeScreen extends StatefulWidget {
  final bool embedded;

  /// From the tab host: each change asks for a silent options reload.
  final ValueListenable<int>? reload;

  /// From the tab host: called after a successful save.
  final VoidCallback? onSaved;

  const FuelIntakeScreen({
    super.key,
    this.embedded = false,
    this.reload,
    this.onSaved,
  });

  @override
  State<FuelIntakeScreen> createState() => _FuelIntakeScreenState();
}

class _FuelIntakeScreenState extends State<FuelIntakeScreen>
    with FuelSilentReload<FuelIntakeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _invoiceCtrl = TextEditingController();
  final _stationNameCtrl = TextEditingController();
  final _odometerCtrl = TextEditingController();
  final _driverCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<Map<String, dynamic>> _equipment = [];
  String? _equipmentId;
  String _stationKind = 'china';
  String _fuelType = 'diesel';
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    listenForReload(widget.reload);
  }

  @override
  void didUpdateWidget(FuelIntakeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    listenForReload(widget.reload);
  }

  @override
  void dispose() {
    listenForReload(null);
    _quantityCtrl.dispose();
    _unitPriceCtrl.dispose();
    _invoiceCtrl.dispose();
    _stationNameCtrl.dispose();
    _odometerCtrl.dispose();
    _driverCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  bool get optionsReady => !_loading && _error == null;

  @override
  bool get submitInProgress => _submitting;

  @override
  void applyOptions(Map<String, List<Map<String, dynamic>>> opts) {
    _equipment = opts['equipment'] ?? const [];
    if (_equipmentId != null &&
        !_equipment.any((e) => fuelEquipmentIdOf(e) == _equipmentId)) {
      _equipmentId = null;
    }
  }

  Future<void> _load() async {
    final ticket = beginLoad();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final opts = await FuelService.loadOptions();
      if (!mounted || !isLatestLoad(ticket)) return;
      setState(() {
        applyOptions(opts);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || !isLatestLoad(ticket)) return;
      setState(() {
        _error = resolveApiError(e, fallback: 'Мэдээлэл ачаалахад алдаа гарлаа');
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_equipmentId == null) {
      _snack('Техник сонгоно уу');
      return;
    }
    final qty = num.tryParse(_quantityCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      _snack('Тоо хэмжээ 0-ээс их байх ёстой');
      return;
    }
    final unitPrice = _unitPriceCtrl.text.trim().isEmpty
        ? null
        : num.tryParse(_unitPriceCtrl.text.trim());

    setState(() => _submitting = true);
    var saved = false;
    try {
      final row = await FuelService.createIntake({
        'intakeDate': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'stationKind': _stationKind,
        'stationName': _stationNameCtrl.text.trim().isEmpty
            ? null
            : _stationNameCtrl.text.trim(),
        'equipmentId': _equipmentId,
        'fuelType': _fuelType,
        'quantity': qty,
        if (unitPrice != null) 'unitPrice': unitPrice,
        'invoiceNumber': _invoiceCtrl.text.trim().isEmpty
            ? null
            : _invoiceCtrl.text.trim(),
        'odometer': _odometerCtrl.text.trim().isEmpty
            ? null
            : num.tryParse(_odometerCtrl.text.trim()),
        'driverName':
            _driverCtrl.text.trim().isEmpty ? null : _driverCtrl.text.trim(),
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      });
      saved = true;
      if (!mounted) return;
      _snack('Авалт бүртгэгдлээ (${row['number'] ?? ''})', ok: true);
      _quantityCtrl.clear();
      _unitPriceCtrl.clear();
      _invoiceCtrl.clear();
      _stationNameCtrl.clear();
      _odometerCtrl.clear();
      _driverCtrl.clear();
      _notesCtrl.clear();
      setState(() => _equipmentId = null);
    } catch (e) {
      if (!mounted) return;
      _snack(resolveApiError(e));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        submitEnded(saved: saved, onSaved: widget.onSaved);
      }
    }
  }

  void _snack(String msg, {bool ok = false}) {
    showAppSnack(context, msg, ok: ok, error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorRetry(message: _error!, onRetry: _load);
    }

    return FormPageBody(
      formKey: _formKey,
      button: MainButton(
        label: 'Бүртгэх',
        loading: _submitting,
        onPressed: _submitting ? null : _submit,
      ),
      children: [
        Text(
          'Хятад эсвэл УБ станцаас техник рүү түлш авалт',
          style: GoogleFonts.onest(
            fontSize: 14,
            height: 20 / 14,
            color: AppTheme.muted,
          ),
        ),
        LabeledField(
          label: 'Станц',
          child: AppDropdown<String>(
            value: _stationKind,
            hint: 'Станц',
            items: _stations
                .map(
                  (s) => DropdownMenuItem(
                    value: s['value'],
                    child: Text(s['label']!),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _stationKind = v);
            },
          ),
        ),
        LabeledField(
          label: 'Станцын нэр',
          child: TextFormField(
            controller: _stationNameCtrl,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Сонголттой'),
          ),
        ),
        LabeledField(
          label: 'Техник',
          child: FuelEquipmentPicker(
            equipment: _equipment,
            value: _equipmentId,
            hint: 'Техник хайх…',
            onChanged: (id) => setState(() => _equipmentId = id),
          ),
        ),
        LabeledField(
          label: 'Түлшний төрөл',
          child: AppDropdown<String>(
            value: _fuelType,
            hint: 'Төрөл',
            items: _fuelTypes
                .map(
                  (t) => DropdownMenuItem(
                    value: t['value'],
                    child: Text(t['label']!),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _fuelType = v);
            },
          ),
        ),
        LabeledField(
          label: 'Литр',
          child: BigNumberField(
            controller: _quantityCtrl,
            hint: '200',
            validator: (v) {
              final n = num.tryParse(v?.trim() ?? '');
              if (n == null || n <= 0) return 'Оруулна уу';
              return null;
            },
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LabeledField(
                label: 'Нэгж үнэ',
                child: TextFormField(
                  controller: _unitPriceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: appInputTextStyle,
                  decoration: appInputDecoration(hint: 'Сонголттой'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LabeledField(
                label: 'Нэхэмжлэх №',
                child: TextFormField(
                  controller: _invoiceCtrl,
                  style: appInputTextStyle,
                  decoration: appInputDecoration(hint: 'Сонголттой'),
                ),
              ),
            ),
          ],
        ),
        LabeledField(
          label: 'Одометр',
          child: TextFormField(
            controller: _odometerCtrl,
            keyboardType: TextInputType.number,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Сонголттой'),
          ),
        ),
        LabeledField(
          label: 'Жолоочын нэр',
          child: TextFormField(
            controller: _driverCtrl,
            textCapitalization: TextCapitalization.words,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Жолоочийн нэр'),
          ),
        ),
        LabeledField(
          label: 'Тайлбар',
          child: TextFormField(
            controller: _notesCtrl,
            maxLines: 3,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Сонголттой'),
          ),
        ),
      ],
    );
  }
}
