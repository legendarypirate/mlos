import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../services/mobile_session_store.dart';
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

/// Түлш шилжилт — register fuel moved between two vehicles.
class FuelTransferScreen extends StatefulWidget {
  final bool embedded;

  /// From the tab host: each change asks for a silent options reload.
  final ValueListenable<int>? reload;

  /// From the tab host: called after a successful save.
  final VoidCallback? onSaved;

  const FuelTransferScreen({
    super.key,
    this.embedded = false,
    this.reload,
    this.onSaved,
  });

  @override
  State<FuelTransferScreen> createState() => _FuelTransferScreenState();
}

class _FuelTransferScreenState extends State<FuelTransferScreen>
    with FuelSilentReload<FuelTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityCtrl = TextEditingController();
  final _fromOdoCtrl = TextEditingController();
  final _toOdoCtrl = TextEditingController();
  final _receiverDriverCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<Map<String, dynamic>> _equipment = [];
  String? _fromId;
  String? _toId;
  String _fuelType = 'diesel';
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    listenForReload(widget.reload);
    mobileSessionStore.addListener(_syncGivingDriver);
    _syncGivingDriver();
  }

  void _syncGivingDriver() {
    final name = mobileSessionStore.userName.trim();
    if (name.isNotEmpty && mounted) setState(() {});
  }

  String get _givingDriverName => mobileSessionStore.userName.trim();

  @override
  void didUpdateWidget(FuelTransferScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    listenForReload(widget.reload);
  }

  @override
  void dispose() {
    listenForReload(null);
    mobileSessionStore.removeListener(_syncGivingDriver);
    _quantityCtrl.dispose();
    _fromOdoCtrl.dispose();
    _toOdoCtrl.dispose();
    _receiverDriverCtrl.dispose();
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
    if (_fromId != null &&
        !_equipment.any((e) => fuelEquipmentIdOf(e) == _fromId)) {
      _fromId = null;
    }
    if (_toId != null &&
        !_equipment.any((e) => fuelEquipmentIdOf(e) == _toId)) {
      _toId = null;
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
    if (_fromId == null || _toId == null) {
      _snack('Хоёр техник сонгоно уу');
      return;
    }
    if (_fromId == _toId) {
      _snack('Өгсөн / авсан техник өөр байх ёстой');
      return;
    }
    final qty = num.tryParse(_quantityCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      _snack('Тоо хэмжээ 0-ээс их байх ёстой');
      return;
    }

    setState(() => _submitting = true);
    var saved = false;
    try {
      final row = await FuelService.createTransfer({
        'transferDate': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'fromEquipmentId': _fromId,
        'toEquipmentId': _toId,
        'fuelType': _fuelType,
        'quantity': qty,
        'fromOdometer': _fromOdoCtrl.text.trim().isEmpty
            ? null
            : num.tryParse(_fromOdoCtrl.text.trim()),
        'toOdometer': _toOdoCtrl.text.trim().isEmpty
            ? null
            : num.tryParse(_toOdoCtrl.text.trim()),
        'receiverDriverName': _receiverDriverCtrl.text.trim().isEmpty
            ? null
            : _receiverDriverCtrl.text.trim(),
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      });
      saved = true;
      if (!mounted) return;
      _snack('Шилжилт бүртгэгдлээ (${row['number'] ?? ''})', ok: true);
      _quantityCtrl.clear();
      _fromOdoCtrl.clear();
      _toOdoCtrl.clear();
      _receiverDriverCtrl.clear();
      _notesCtrl.clear();
      setState(() {
        _fromId = null;
        _toId = null;
      });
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
          'Хоёр техникийн хооронд түлш шилжүүлэх бүртгэл',
          style: GoogleFonts.onest(
            fontSize: 14,
            height: 20 / 14,
            color: AppTheme.muted,
          ),
        ),
        LabeledField(
          label: 'Өгсөн техник',
          child: FuelEquipmentPicker(
            equipment: _equipment,
            value: _fromId,
            hint: 'Өгсөн техник хайх…',
            includeLatestIntake: true,
            onChanged: (id) => setState(() => _fromId = id),
          ),
        ),
        LabeledField(
          label: 'Авсан техник',
          child: FuelEquipmentPicker(
            equipment: _equipment,
            value: _toId,
            hint: 'Авсан техник хайх…',
            onChanged: (id) => setState(() => _toId = id),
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
          label: 'Тоо хэмжээ (литр)',
          child: BigNumberField(
            controller: _quantityCtrl,
            hint: 'Жишээ: 200',
            validator: (v) {
              final n = num.tryParse(v?.trim() ?? '');
              if (n == null || n <= 0) return 'Литрийн хэмжээ оруулна уу';
              return null;
            },
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LabeledField(
                label: 'Өгсөн км',
                child: TextFormField(
                  controller: _fromOdoCtrl,
                  keyboardType: TextInputType.number,
                  style: appInputTextStyle,
                  decoration: appInputDecoration(hint: 'Сонголттой'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LabeledField(
                label: 'Авсан км',
                child: TextFormField(
                  controller: _toOdoCtrl,
                  keyboardType: TextInputType.number,
                  style: appInputTextStyle,
                  decoration: appInputDecoration(hint: 'Сонголттой'),
                ),
              ),
            ),
          ],
        ),
        LabeledField(
          label: 'Өгсөн жолооч',
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.screenBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.line, width: 1.5),
            ),
            child: Text(
              _givingDriverName.isEmpty
                  ? 'Нэвтэрсэн хэрэглэгч олдсонгүй'
                  : _givingDriverName,
              style: GoogleFonts.onest(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _givingDriverName.isEmpty
                    ? AppTheme.muted
                    : AppTheme.text,
              ),
            ),
          ),
        ),
        LabeledField(
          label: 'Авсан жолооч',
          child: TextFormField(
            controller: _receiverDriverCtrl,
            textCapitalization: TextCapitalization.words,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Авсан техникийн жолооч'),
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
