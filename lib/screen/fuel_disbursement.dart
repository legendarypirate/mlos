import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../color/color.dart';
import '../services/cloudinary_upload.dart';
import '../services/fuel_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/form_fields.dart';
import '../widgets/fuel_equipment_picker.dart';
import '../widgets/main_button.dart';
import '../widgets/status_text.dart';
import 'fuel_issue_list.dart';
import 'fuel_silent_reload.dart';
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

  /// From the tab host: each change asks for a silent options reload.
  final ValueListenable<int>? reload;

  /// From the tab host: called after a successful save.
  final VoidCallback? onSaved;

  const FuelDisbursementScreen({
    super.key,
    this.embedded = false,
    this.reload,
    this.onSaved,
  });

  @override
  State<FuelDisbursementScreen> createState() => _FuelDisbursementScreenState();
}

class _FuelDisbursementScreenState extends State<FuelDisbursementScreen>
    with FuelSilentReload<FuelDisbursementScreen> {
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
    listenForReload(widget.reload);
  }

  @override
  void didUpdateWidget(FuelDisbursementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    listenForReload(widget.reload);
  }

  @override
  void dispose() {
    listenForReload(null);
    _quantityCtrl.dispose();
    _odometerCtrl.dispose();
    _engineHoursCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  bool get optionsReady => !_loading && _error == null;

  @override
  bool get submitInProgress => _submitting;

  @override
  void applyOptions(Map<String, List<Map<String, dynamic>>> opts) {
    _tanks = opts['tanks'] ?? const [];
    _equipment = opts['equipment'] ?? const [];
    _users = opts['employees'] ?? const [];
    _projects = opts['projects'] ?? const [];
    if (_equipmentId != null &&
        !_equipment.any((e) => fuelEquipmentIdOf(e) == _equipmentId)) {
      _equipmentId = null;
    }
    if (_tankId != null && !_tanks.any((t) => _idOf(t) == _tankId)) {
      _tankId = null;
    }
    if (_driverId != null &&
        !_driverChoices().any((u) => _idOf(u) == _driverId)) {
      _driverId = null;
    }
    if (_projectId != null &&
        !_projects.any((p) => _idOf(p) == _projectId)) {
      _projectId = null;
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
    var saved = false;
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
      saved = true;
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FuelQrScreen(issue: issue)),
      );
      if (mounted) _resetForm();
    } catch (e) {
      if (mounted) _snack(resolveApiError(e));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        submitEnded(saved: saved, onSaved: widget.onSaved);
      }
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
    showAppSnack(context, msg, ok: ok, error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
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
            const ScreenHeader(title: 'Шатахуун олголт', showBack: true),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _errorView() => ErrorRetry(message: _error!, onRetry: _load);

  Widget _form() {
    final blocked = _selectedEquipmentRow();
    return FormPageBody(
      formKey: _formKey,
      button: MainButton(
        label: 'Олголт үүсгэх',
        loading: _submitting,
        onPressed: _submitting ? null : _submit,
      ),
      children: [
        SecondaryButton(
          label: 'Олголтууд · Падааны мэдээлэл',
          icon: Icons.receipt_long_outlined,
          height: 52,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const FuelIssueListScreen(),
            ),
          ),
        ),
        LabeledField(label: 'Түлш олгосон огноо *', child: _dateField()),
        LabeledField(
          label: 'Техник / машин *',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              FuelEquipmentPicker(
                equipment: _equipment,
                value: _equipmentId,
                respectFuelIssueGate: true,
                onChanged: (id) => setState(() => _equipmentId = id),
              ),
              if (blocked != null && fuelEquipmentIssueBlocked(blocked))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: StatusText(
                    fuelEquipmentIssueBlockReason(blocked)!,
                    tone: StatusTone.warning,
                  ),
                ),
            ],
          ),
        ),
        LabeledField(
          label: 'Жолооч (заавал биш)',
          child: AppDropdown<String>(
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
        ),
        LabeledField(
          label: 'Тоо хэмжээ (литр) *',
          child: BigNumberField(
            controller: _quantityCtrl,
            hint: '0.0',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Заавал' : null,
          ),
        ),
        LabeledField(
          label: 'Сав *',
          child: AppDropdown<String>(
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
        ),
        LabeledField(
          label: 'Түлшний төрөл *',
          child: AppDropdown<String>(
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
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LabeledField(
                label: 'Гүйлт (км, заавал биш)',
                child: TextFormField(
                  controller: _odometerCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: appInputTextStyle,
                  decoration: appInputDecoration(hint: '0'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LabeledField(
                label: 'Мотор цаг (заавал биш)',
                child: TextFormField(
                  controller: _engineHoursCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: appInputTextStyle,
                  decoration: appInputDecoration(hint: '0'),
                ),
              ),
            ),
          ],
        ),
        LabeledField(
          label: 'Нэмэлт түлшний зөвшөөрөл',
          child: TextFormField(
            controller: _notesCtrl,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Нэмэлт түлшний зөвшөөрөл'),
          ),
        ),
        LabeledField(
          label: 'Машины урд талын зураг *',
          child: _truckPhotoField(),
        ),
        LabeledField(
          label: 'Төсөл (заавал биш)',
          child: AppDropdown<String>(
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
        ),
      ],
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
    final photo = _truckPhoto;
    if (photo == null) {
      return Material(
        color: AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppTheme.controlBorder, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _submitting ? null : _captureTruckFront,
          child: SizedBox(
            height: 132,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.photo_camera_outlined,
                  size: 34,
                  color: AppTheme.accent,
                ),
                const SizedBox(height: 8),
                Text(
                  'Урд талын зураг авах',
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 180,
            child: Image.file(File(photo.path), fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            _photoAction(
              'Дахин авах',
              Icons.photo_camera_outlined,
              AppTheme.accent,
              _captureTruckFront,
            ),
            const SizedBox(width: 8),
            _photoAction(
              'Арилгах',
              Icons.delete_outline_rounded,
              AppTheme.danger,
              _clearTruckPhoto,
            ),
          ],
        ),
      ],
    );
  }

  Widget _photoAction(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return TextButton.icon(
      onPressed: _submitting ? null : onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        style: GoogleFonts.onest(fontSize: 15, fontWeight: FontWeight.w700),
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
      helpText: 'Түлш олгосон огноо',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _issueDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Widget _dateField() {
    return PickerField(
      value: DateFormat('yyyy-MM-dd').format(_issueDate),
      hint: '',
      icon: Icons.calendar_today_outlined,
      onTap: _submitting ? null : _pickIssueDate,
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
    AppTheme.watch(context);
    final qty = _toNum(_issue['quantity']);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Олголт', showBack: true),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  children: [
                    Text(
                      '${_issue['number'] ?? ''}',
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${qty.toStringAsFixed(1)} литр',
                      style: GoogleFonts.onest(
                        fontSize: 34,
                        height: 41 / 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: AppTheme.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_verified)
                      _verifiedCard()
                    else if (_hasQr)
                      _qrCard()
                    else
                      _successCard(),
                  ],
                ),
              ),
            ),
            BottomActionBar(
              child: MainButton(
                label: 'Дуусгах',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _doneBox({required String title, String? text}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        // Success: neutral box, never the red tint.
        color: AppTheme.segmentBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle_rounded, color: AppTheme.ok, size: 64),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.onest(
              fontSize: 19,
              height: 26 / 19,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(fontSize: 15, color: AppTheme.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _successCard() => _doneBox(
    title: 'Олголт амжилттай бүртгэгдлээ',
    text: 'Савны үлдэгдлээс хасагдсан',
  );

  Widget _qrCard() {
    return Column(
      children: [
        // Always black on white with a white margin, in dark mode too.
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.line),
          ),
          child: QrImageView(
            data: _qrData,
            version: QrVersions.auto,
            size: 240,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Түлш хүлээн авагч жолооч энэ QR-ийг апп-аараа уншуулна',
          textAlign: TextAlign.center,
          style: GoogleFonts.onest(
            fontSize: 16,
            height: 22 / 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.text,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.accent,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Баталгаажилт хүлээж байна…',
              style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
            ),
          ],
        ),
      ],
    );
  }

  Widget _verifiedCard() {
    final verifier = (_issue['verifier'] as Map?)?['username'];
    return _doneBox(
      title: 'Хоёр тал баталгаажууллаа',
      text: verifier != null ? 'Хүлээн авсан: $verifier' : null,
    );
  }
}
