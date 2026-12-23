import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../services/mobile_session_store.dart';
import '../utils/api_error_message.dart';
import '../widgets/fuel_equipment_picker.dart';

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
  const FuelTransferScreen({super.key, this.embedded = false});

  @override
  State<FuelTransferScreen> createState() => _FuelTransferScreenState();
}

class _FuelTransferScreenState extends State<FuelTransferScreen> {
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
    mobileSessionStore.addListener(_syncGivingDriver);
    _syncGivingDriver();
  }

  void _syncGivingDriver() {
    final name = mobileSessionStore.userName.trim();
    if (name.isNotEmpty && mounted) setState(() {});
  }

  String get _givingDriverName => mobileSessionStore.userName.trim();

  @override
  void dispose() {
    mobileSessionStore.removeListener(_syncGivingDriver);
    _quantityCtrl.dispose();
    _fromOdoCtrl.dispose();
    _toOdoCtrl.dispose();
    _receiverDriverCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final opts = await FuelService.loadOptions();
      if (!mounted) return;
      setState(() {
        _equipment = opts['equipment'] ?? const [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _snack(String msg, {bool ok = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            ok ? AppTheme.neonDark : const Color(0xFFED085B),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Дахин оролдох')),
            ],
          ),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text(
            'Хоёр техникийн хооронд түлш шилжүүлэх бүртгэл',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          _label('Өгсөн техник'),
          FuelEquipmentPicker(
            equipment: _equipment,
            value: _fromId,
            hint: 'Өгсөн техник хайх…',
            includeLatestIntake: true,
            onChanged: (id) => setState(() => _fromId = id),
          ),
          const SizedBox(height: 12),
          _label('Авсан техник'),
          FuelEquipmentPicker(
            equipment: _equipment,
            value: _toId,
            hint: 'Авсан техник хайх…',
            onChanged: (id) => setState(() => _toId = id),
          ),
          const SizedBox(height: 12),
          _label('Түлшний төрөл'),
          _dropdown(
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
          const SizedBox(height: 12),
          _label('Тоо хэмжээ (литр)'),
          TextFormField(
            controller: _quantityCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: AppTheme.inputDecoration(hint: 'Жишээ: 200'),
            validator: (v) {
              final n = num.tryParse(v?.trim() ?? '');
              if (n == null || n <= 0) return 'Литрийн хэмжээ оруулна уу';
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Өгсөн км'),
                    TextFormField(
                      controller: _fromOdoCtrl,
                      keyboardType: TextInputType.number,
                      decoration: AppTheme.inputDecoration(hint: 'Сонголттой'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Авсан км'),
                    TextFormField(
                      controller: _toOdoCtrl,
                      keyboardType: TextInputType.number,
                      decoration: AppTheme.inputDecoration(hint: 'Сонголттой'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _label('Өгсөн жолооч'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.screenBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Text(
              _givingDriverName.isEmpty ? 'Нэвтэрсэн хэрэглэгч олдсонгүй' : _givingDriverName,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _givingDriverName.isEmpty ? AppTheme.mutedText : AppTheme.darkText,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _label('Авсан жолооч'),
          TextFormField(
            controller: _receiverDriverCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: AppTheme.inputDecoration(hint: 'Авсан техникийн жолооч'),
          ),
          const SizedBox(height: 12),
          _label('Тайлбар'),
          TextFormField(
            controller: _notesCtrl,
            maxLines: 3,
            decoration: AppTheme.inputDecoration(hint: 'Сонголттой'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neon,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Бүртгэх',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    );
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

  Widget _dropdown({
    required String? value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    String? safe;
    if (value != null) {
      for (final item in items) {
        if (item.value == value) {
          safe = value;
          break;
        }
      }
    }
    return DropdownButtonFormField<String>(
      value: safe,
      isExpanded: true,
      hint: Text(hint, style: GoogleFonts.nunito(color: AppTheme.mutedText)),
      decoration: AppTheme.inputDecoration(hint: ''),
      items: items,
      onChanged: onChanged,
    );
  }
}
