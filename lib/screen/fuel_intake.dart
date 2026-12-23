import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/fuel_equipment_picker.dart';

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
  const FuelIntakeScreen({super.key, this.embedded = false});

  @override
  State<FuelIntakeScreen> createState() => _FuelIntakeScreenState();
}

class _FuelIntakeScreenState extends State<FuelIntakeScreen> {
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
  }

  @override
  void dispose() {
    _quantityCtrl.dispose();
    _unitPriceCtrl.dispose();
    _invoiceCtrl.dispose();
    _stationNameCtrl.dispose();
    _odometerCtrl.dispose();
    _driverCtrl.dispose();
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
            'Хятад эсвэл УБ станцаас техник рүү түлш авалт',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          _label('Станц'),
          _dropdown(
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
          const SizedBox(height: 12),
          _label('Станцын нэр'),
          TextFormField(
            controller: _stationNameCtrl,
            decoration: AppTheme.inputDecoration(hint: 'Сонголттой'),
          ),
          const SizedBox(height: 12),
          _label('Техник'),
          FuelEquipmentPicker(
            equipment: _equipment,
            value: _equipmentId,
            hint: 'Техник хайх…',
            onChanged: (id) => setState(() => _equipmentId = id),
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Литр'),
                    TextFormField(
                      controller: _quantityCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: AppTheme.inputDecoration(hint: '200'),
                      validator: (v) {
                        final n = num.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) return 'Оруулна уу';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Нэгж үнэ'),
                    TextFormField(
                      controller: _unitPriceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: AppTheme.inputDecoration(hint: 'Сонголттой'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Нэхэмжлэх №'),
                    TextFormField(
                      controller: _invoiceCtrl,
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
                    _label('Одометр'),
                    TextFormField(
                      controller: _odometerCtrl,
                      keyboardType: TextInputType.number,
                      decoration: AppTheme.inputDecoration(hint: 'Сонголттой'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _label('Жолоочын нэр'),
          TextFormField(
            controller: _driverCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: AppTheme.inputDecoration(hint: 'Жолоочийн нэр'),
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
