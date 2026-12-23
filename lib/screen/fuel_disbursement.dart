import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../color/color.dart';
import '../services/cloudinary_upload.dart';
import '../services/fuel_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/fuel_equipment_picker.dart';
import 'fuel_issue_list.dart';
import '../widgets/screen_header.dart';

/// Align with back_saas `FUEL_TYPES`.
const _fuelTypes = [
  {'value': 'diesel', 'label': 'Дизель'},
  {'value': 'a92', 'label': 'АИ-92'},
  {'value': 'a95', 'label': 'АИ-95'},
  {'value': 'a80', 'label': 'АИ-80'},
  {'value': 'gas', 'label': 'Газ'},
];

/// Postgres numeric/decimal columns are serialized as strings in JSON, so a
/// blind `as num` cast throws. Parse defensively instead.
num _toNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

String? _idOf(Map<String, dynamic> row) {
  final id = row['id'];
  if (id == null) return null;
  final s = id.toString();
  return s.isEmpty ? null : s;
}

class FuelDisbursementScreen extends StatefulWidget {
  /// When embedded inside a tab host, the screen skips its own Scaffold/header.
  final bool embedded;
  const FuelDisbursementScreen({super.key, this.embedded = false});

  @override
  State<FuelDisbursementScreen> createState() => _FuelDisbursementScreenState();
}

class _FuelDisbursementScreenState extends State<FuelDisbursementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityCtrl = TextEditingController();
  final _odometerCtrl = TextEditingController();
  final _engineHoursCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<Map<String, dynamic>> _tanks = [];
  List<Map<String, dynamic>> _equipment = [];
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _projects = [];

  String? _equipmentId;
  String? _tankId;
  String? _driverId;
  String? _projectId;
  String _fuelType = 'diesel';
  DateTime _issueDate = DateTime.now();
  XFile? _truckPhoto;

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
    _odometerCtrl.dispose();
    _engineHoursCtrl.dispose();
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
        _tanks = opts['tanks'] ?? const [];
        _equipment = opts['equipment'] ?? const [];
        _users = opts['employees'] ?? const [];
        _projects = opts['projects'] ?? const [];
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

  Map<String, dynamic>? _selectedEquipmentRow() {
    if (_equipmentId == null) return null;
    for (final e in _equipment) {
      if (fuelEquipmentIdOf(e) == _equipmentId) return e;
    }
    return null;
  }

  num _stockOf(String? tankId) {
    final tank = _tanks.firstWhere(
      (t) => _idOf(t) == tankId,
      orElse: () => const {},
    );
    return _toNum(tank['currentStock'] ?? tank['current_stock']);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_equipmentId == null) {
      _snack('Техник / машин сонгоно уу');
      return;
    }
    final selectedEq = _selectedEquipmentRow();
    if (selectedEq != null && fuelEquipmentIssueBlocked(selectedEq)) {
      _snack(
        fuelEquipmentIssueBlockReason(selectedEq) ??
            'Төслийн тээврийн рейс дуусгана уу',
      );
      return;
    }
    if (_tankId == null) {
      _snack('Сав сонгоно уу');
      return;
    }
    final qty = num.tryParse(_quantityCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      _snack('Тоо хэмжээ 0-ээс их байх ёстой');
      return;
    }
    if (qty > _stockOf(_tankId)) {
      _snack('Савны үлдэгдэл хүрэлцэхгүй (${_stockOf(_tankId)} л)');
      return;
    }
    if (_truckPhoto == null) {
      _snack('Машины урд талын зураг авна уу');
      return;
    }

    setState(() => _submitting = true);
    try {
      final photoUrl = await CloudinaryUpload.uploadImage(
        filePath: _truckPhoto!.path,
        folder: 'fuel',
      );
      final issue = await FuelService.createIssue({
        'issueDate': DateFormat('yyyy-MM-dd').format(_issueDate),
        'equipmentId': _equipmentId,
        'tankId': _tankId,
        if (_driverId != null) 'driverId': _driverId,
        if (_projectId != null) 'projectId': _projectId,
        'fuelType': _fuelType,
        'quantity': qty,
        'odometer': _odometerCtrl.text.trim().isEmpty
            ? null
            : num.tryParse(_odometerCtrl.text.trim()),
        'engineHours': _engineHoursCtrl.text.trim().isEmpty
            ? null
            : num.tryParse(_engineHoursCtrl.text.trim()),
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        'truckFrontPhotoUrl': photoUrl,
      });
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FuelQrScreen(issue: issue)),
      );
      if (mounted) _resetForm();
    } catch (e) {
      if (mounted) _snack(resolveApiError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _resetForm() {
    setState(() {
      _quantityCtrl.clear();
      _odometerCtrl.clear();
      _engineHoursCtrl.clear();
      _notesCtrl.clear();
      _equipmentId = null;
      _tankId = null;
      _driverId = null;
      _projectId = null;
      _fuelType = 'diesel';
      _issueDate = DateTime.now();
      _truckPhoto = null;
    });
  }

  Future<void> _captureTruckFront() async {
    if (_submitting) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked == null || !mounted) return;
    setState(() => _truckPhoto = picked);
  }

  void _clearTruckPhoto() {
    if (_submitting) return;
    setState(() => _truckPhoto = null);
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
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? _errorView()
            : _form();

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'ШАТАХУУН ОЛГОЛТ', showBack: true),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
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

  Widget _form() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FuelIssueListScreen(),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: Text(
                  'Олголтууд · Падааны мэдээлэл',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _label('Түлш олгосон огноо *'),
            _dateField(),
            const SizedBox(height: 16),
            _label('Техник / машин *'),
            FuelEquipmentPicker(
              equipment: _equipment,
              value: _equipmentId,
              respectFuelIssueGate: true,
              onChanged: (id) => setState(() => _equipmentId = id),
            ),
            if (_selectedEquipmentRow() case final row?
                when fuelEquipmentIssueBlocked(row))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  fuelEquipmentIssueBlockReason(row)!,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            _label('Жолооч (заавал биш)'),
            _dropdown<String>(
              value: _driverId,
              hint: 'Сонгох',
              items: _driverChoices()
                  .map((u) {
                    final id = _idOf(u);
                    if (id == null) return null;
                    return DropdownMenuItem<String>(
                      value: id,
                      child: Text(
                        _employeeLabel(u),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  })
                  .whereType<DropdownMenuItem<String>>()
                  .toList(),
              onChanged: (v) => setState(() => _driverId = v),
            ),
            const SizedBox(height: 16),
            _label('Тоо хэмжээ (литр) *'),
            TextFormField(
              controller: _quantityCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: AppTheme.inputDecoration(hint: '0.0'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Заавал' : null,
            ),
            const SizedBox(height: 16),
            _label('Сав *'),
            _dropdown<String>(
              value: _tankId,
              hint: _tanks.isEmpty ? 'Сав олдсонгүй' : 'Сонгох',
              items: _tanks
                  .map((t) {
                    final id = _idOf(t);
                    if (id == null) return null;
                    final stock =
                        _toNum(t['currentStock'] ?? t['current_stock']);
                    return DropdownMenuItem<String>(
                      value: id,
                      child: Text(
                        '${t['name']} — ${stock.toStringAsFixed(0)} л',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  })
                  .whereType<DropdownMenuItem<String>>()
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _tankId = v;
                  final tank = _tanks.firstWhere(
                    (t) => _idOf(t) == v,
                    orElse: () => const {},
                  );
                  final ft = tank['fuelType'] ?? tank['fuel_type'];
                  if (ft is String && ft.isNotEmpty) _fuelType = ft;
                });
              },
            ),
            const SizedBox(height: 16),
            _label('Түлшний төрөл *'),
            _dropdown<String>(
              value: _fuelType,
              hint: 'Сонгох',
              items: _fuelTypes
                  .map((t) => DropdownMenuItem<String>(
                        value: t['value'],
                        child: Text(t['label']!),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _fuelType = v ?? 'diesel'),
            ),
            const SizedBox(height: 16),
            _label('Гүйлт (км, заавал биш)'),
            TextFormField(
              controller: _odometerCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: AppTheme.inputDecoration(hint: '0'),
            ),
            const SizedBox(height: 16),
            _label('Мотор цаг (заавал биш)'),
            TextFormField(
              controller: _engineHoursCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: AppTheme.inputDecoration(hint: '0'),
            ),
            const SizedBox(height: 16),
            _label('Нэмэлт түлшний зөвшөөрөл'),
            TextFormField(
              controller: _notesCtrl,
              decoration: AppTheme.inputDecoration(hint: 'Нэмэлт түлшний зөвшөөрөл'),
            ),
            const SizedBox(height: 16),
            _label('Машины урд талын зураг *'),
            _truckPhotoField(),
            const SizedBox(height: 16),
            _label('Төсөл (заавал биш)'),
            _dropdown<String>(
              value: _projectId,
              hint: 'Сонгох',
              items: _projects
                  .map((p) {
                    final id = _idOf(p);
                    if (id == null) return null;
                    return DropdownMenuItem<String>(
                      value: id,
                      child: Text(
                        '${p['name'] ?? ''}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  })
                  .whereType<DropdownMenuItem<String>>()
                  .toList(),
              onChanged: (v) => setState(() => _projectId = v),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: AppTheme.primaryButtonStyle,
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'ОЛГОЛТ ҮҮСГЭХ',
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

  /// Vehicle driver for the issue — not the logged-in нярав/admin.
  /// If the API omitted `isDriver`, keep the full list (older backends).
  List<Map<String, dynamic>> _driverChoices() {
    final flagged = _users.where((u) => u['isDriver'] == true).toList();
    if (flagged.isNotEmpty) return flagged;
    if (_users.any((u) => u.containsKey('isDriver'))) return flagged;
    return _users;
  }

  String _employeeLabel(Map<String, dynamic> u) {
    final last = (u['lastName'] ?? '').toString();
    final first = (u['firstName'] ?? '').toString();
    final full = '$last $first'.trim();
    if (full.isNotEmpty) return full;
    return (u['username'] ?? u['code'] ?? u['fullName'] ?? 'Жолооч').toString();
  }

  Widget _truckPhotoField() {
    return InkWell(
      onTap: _submitting || _truckPhoto != null ? null : _captureTruckFront,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: _truckPhoto == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 36,
                    color: AppTheme.mutedText,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Урд талын зураг авах',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(_truckPhoto!.path), fit: BoxFit.cover),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _photoActionChip(
                          'Арилгах',
                          onTap: _clearTruckPhoto,
                        ),
                        const SizedBox(width: 8),
                        _photoActionChip(
                          'Дахин авах',
                          onTap: _captureTruckFront,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _photoActionChip(String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: _submitting ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Future<void> _pickIssueDate() async {
    if (_submitting) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _issueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'ТҮЛШ ОЛГОСОН ОГНОО',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _issueDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Widget _dateField() {
    return InkWell(
      onTap: _submitting ? null : _pickIssueDate,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: AppTheme.inputDecoration(hint: ''),
        child: Row(
          children: [
            Expanded(
              child: Text(
                DateFormat('yyyy-MM-dd').format(_issueDate),
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkText,
                ),
              ),
            ),
            Icon(Icons.calendar_today_outlined, size: 20, color: AppTheme.mutedText),
          ],
        ),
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

  Widget _dropdown<T>({
    required T? value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    T? safeValue;
    if (value != null) {
      for (final item in items) {
        if (item.value == value) {
          safeValue = value;
          break;
        }
      }
    }
    return DropdownButtonFormField<T>(
      value: safeValue,
      isExpanded: true,
      hint: Text(hint, style: GoogleFonts.nunito(color: AppTheme.mutedText)),
      decoration: AppTheme.inputDecoration(hint: ''),
      items: items,
      onChanged: onChanged,
    );
  }
}

/// After create: show QR when backend returns a verify token; otherwise success.
class FuelQrScreen extends StatefulWidget {
  final Map<String, dynamic> issue;
  const FuelQrScreen({super.key, required this.issue});

  @override
  State<FuelQrScreen> createState() => _FuelQrScreenState();
}

class _FuelQrScreenState extends State<FuelQrScreen> {
  late Map<String, dynamic> _issue;
  Timer? _poll;

  String? get _verifyToken {
    final t = _issue['verifyToken'] ?? _issue['verify_token'];
    if (t == null) return null;
    final s = t.toString();
    return s.isEmpty ? null : s;
  }

  bool get _hasQr => _verifyToken != null;
  bool get _verified => _issue['status'] == 'verified';

  @override
  void initState() {
    super.initState();
    _issue = widget.issue;
    _startPolling();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _startPolling() {
    if (!_hasQr || _verified) return;
    final id = _issue['id']?.toString();
    if (id == null || id.isEmpty) return;
    _poll = Timer.periodic(const Duration(seconds: 3), (_) async {
      final fresh = await FuelService.getIssue(id);
      if (!mounted || fresh == null) return;
      if (fresh['status'] == 'verified') {
        setState(() => _issue = fresh);
        _poll?.cancel();
      }
    });
  }

  String get _qrData {
    return '{"type":"fuel_issue","id":"${_issue['id']}","token":"${_verifyToken ?? ''}"}';
  }

  @override
  Widget build(BuildContext context) {
    final qty = _toNum(_issue['quantity']);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'ОЛГОЛТ', showBack: true),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  children: [
                    Text(
                      '${_issue['number'] ?? ''}',
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${qty.toStringAsFixed(1)} литр',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: AppTheme.mutedText,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_verified)
                      _verifiedCard()
                    else if (_hasQr)
                      _qrCard()
                    else
                      _successCard(),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: AppTheme.primaryButtonStyle,
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'ДУУСГАХ',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.onNeon,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _successCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppTheme.neon.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle, color: AppTheme.neon, size: 56),
          ),
          const SizedBox(height: 16),
          Text(
            'Олголт амжилттай бүртгэгдлээ',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Савны үлдэгдлээс хасагдсан',
            style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
          ),
        ],
      ),
    );
  }

  Widget _qrCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: QrImageView(
              data: _qrData,
              version: QrVersions.auto,
              size: 220,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Түлш хүлээн авагч жолооч энэ QR-ийг апп-аараа уншуулна',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text(
                'Баталгаажилт хүлээж байна…',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AppTheme.mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verifiedCard() {
    final verifier = (_issue['verifier'] as Map?)?['username'];
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppTheme.neon.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle, color: AppTheme.neon, size: 56),
          ),
          const SizedBox(height: 16),
          Text(
            'Хоёр тал баталгаажууллаа',
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
          if (verifier != null) ...[
            const SizedBox(height: 6),
            Text(
              'Хүлээн авсан: $verifier',
              style:
                  GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
            ),
          ],
        ],
      ),
    );
  }
}

