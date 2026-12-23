import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../data/coal_checklist.dart';
import '../inspection_api.dart';
import '../models/inspection_models.dart';

class InspectionSetupScreen extends StatefulWidget {
  final InspectionSession session;

  const InspectionSetupScreen({super.key, required this.session});

  @override
  State<InspectionSetupScreen> createState() => _InspectionSetupScreenState();
}

class _InspectionSetupScreenState extends State<InspectionSetupScreen> {
  late HandoverKind _kind;
  late final TextEditingController _make;
  late final TextEditingController _model;
  late final TextEditingController _chassis;
  late final TextEditingController _km;
  late final TextEditingController _year;
  late final TextEditingController _company;
  late final TextEditingController _trailer1;
  late final TextEditingController _trailer1Customs;
  late final TextEditingController _trailer1Chassis;
  late final TextEditingController _trailer1Year;
  late final TextEditingController _trailer2;
  late final TextEditingController _trailer2Customs;
  late final TextEditingController _trailer2Chassis;
  late final TextEditingController _trailer2Year;
  late final TextEditingController _mechanic;
  late final TextEditingController _manager;
  late final TextEditingController _comment;
  String? _route;
  String? _routeError;
  List<String> _routes = List<String>.from(coalRoutes);
  List<Map<String, dynamic>> _equipments = const [];
  List<Map<String, dynamic>> _drivers = const [];
  String? _selectedEquipmentId;
  String? _driverId;
  String? _receiverId;
  bool _loadingEquipment = false;
  bool _loadingDrivers = false;
  /// 0 = no trailer, 1 = one, 2 = two (Чиргүүл нэмэх товчоор нэмнэ).
  late int _trailerCount;
  final _routeKey = GlobalKey();

  void _showAlert(String message, {Color? background}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: background ?? const Color(0xFF1F2937),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _scrollToRoute() {
    final ctx = _routeKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      alignment: 0.2,
    );
  }

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    _kind = s.kind;
    _make = TextEditingController(text: s.tractorMake);
    _model = TextEditingController(text: s.tractorModel);
    _chassis = TextEditingController(text: s.chassisNumber);
    _km = TextEditingController(text: s.odometerKm);
    _year = TextEditingController(text: s.manufactureYear);
    _company = TextEditingController(text: s.companyName);
    _trailer1 = TextEditingController(text: s.trailer1Plate);
    _trailer1Customs = TextEditingController(text: s.trailer1Customs);
    _trailer1Chassis = TextEditingController(text: s.trailer1Chassis);
    _trailer1Year = TextEditingController(text: s.trailer1Year);
    _trailer2 = TextEditingController(text: s.trailer2Plate);
    _trailer2Customs = TextEditingController(text: s.trailer2Customs);
    _trailer2Chassis = TextEditingController(text: s.trailer2Chassis);
    _trailer2Year = TextEditingController(text: s.trailer2Year);
    _mechanic = TextEditingController(text: s.mechanicName);
    _manager = TextEditingController(text: s.managerName);
    _comment = TextEditingController(text: s.comment);
    _route = s.route.isEmpty ? null : s.route;
    _selectedEquipmentId =
        s.tractorEquipmentId.isEmpty ? null : s.tractorEquipmentId;
    if (s.trailer2Plate.trim().isNotEmpty) {
      _trailerCount = 2;
    } else if (s.trailer1Plate.trim().isNotEmpty) {
      _trailerCount = 1;
    } else {
      _trailerCount = 0;
    }
    _loadEquipments();
    _loadDrivers();
    _loadRoutes();
  }

  @override
  void dispose() {
    _make.dispose();
    _model.dispose();
    _chassis.dispose();
    _km.dispose();
    _year.dispose();
    _company.dispose();
    _trailer1.dispose();
    _trailer1Customs.dispose();
    _trailer1Chassis.dispose();
    _trailer1Year.dispose();
    _trailer2.dispose();
    _trailer2Customs.dispose();
    _trailer2Chassis.dispose();
    _trailer2Year.dispose();
    _mechanic.dispose();
    _manager.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _loadEquipments() async {
    setState(() => _loadingEquipment = true);
    try {
      final items = await InspectionApi.equipmentOptions();
      if (!mounted) return;
      setState(() {
        _equipments = items;
        _applySelectedEquipment(preserveExisting: true);
      });
    } finally {
      if (mounted) setState(() => _loadingEquipment = false);
    }
  }

  Future<void> _loadRoutes() async {
    final items = await InspectionApi.routes();
    if (!mounted || items == null) return;
    setState(() {
      final names = [...items];
      final selected = _route?.trim() ?? '';
      if (selected.isNotEmpty && !names.contains(selected)) {
        names.insert(0, selected);
      }
      _routes = names;
    });
  }

  Future<void> _loadDrivers() async {
    setState(() => _loadingDrivers = true);
    try {
      final items = await InspectionApi.drivers();
      if (!mounted) return;
      final s = widget.session;
      setState(() {
        _drivers = items;
        _driverId = _matchDriverId(id: s.driverId, name: s.driverName);
        _receiverId = _matchDriverId(id: s.receiverId, name: s.receiverName);
      });
    } finally {
      if (mounted) setState(() => _loadingDrivers = false);
    }
  }

  String _driverFullName(Map<String, dynamic> row) {
    final last = (row['lastName'] ?? '').toString().trim();
    final first = (row['firstName'] ?? '').toString().trim();
    final full = '$last $first'.trim();
    if (full.isNotEmpty) return full;
    final code = (row['code'] ?? '').toString().trim();
    return code.isNotEmpty ? code : 'Жолооч';
  }

  String _driverPhone(Map<String, dynamic> row) {
    return (row['phone'] ?? '').toString().trim();
  }

  Map<String, dynamic>? _driverById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final row in _drivers) {
      if (row['id']?.toString() == id) return row;
    }
    return null;
  }

  String? _matchDriverId({required String id, required String name}) {
    if (id.isNotEmpty && _driverById(id) != null) return id;
    final needle = name.trim();
    if (needle.isEmpty) return null;
    for (final row in _drivers) {
      if (_driverFullName(row) == needle) return row['id']?.toString();
    }
    return null;
  }

  void _setControllerText(
    TextEditingController controller,
    String? value, {
    required bool preserveExisting,
    bool upperCase = false,
  }) {
    final next = (value ?? '').trim();
    if (preserveExisting && controller.text.trim().isNotEmpty) return;
    controller.text = upperCase && next.isNotEmpty ? next.toUpperCase() : next;
  }

  void _clearTrailerSlot({
    required TextEditingController plate,
    required TextEditingController customs,
    required TextEditingController chassis,
    required TextEditingController year,
  }) {
    plate.clear();
    customs.clear();
    chassis.clear();
    year.clear();
  }

  void _applyTrailerFromRegistry(
    Map<String, dynamic>? trailer, {
    required TextEditingController plate,
    required TextEditingController customs,
    required TextEditingController chassis,
    required TextEditingController year,
    required bool preserveExisting,
  }) {
    if (trailer == null) return;
    _setControllerText(
      plate,
      trailer['plateNumber']?.toString(),
      preserveExisting: preserveExisting,
      upperCase: true,
    );
    _setControllerText(
      customs,
      trailer['serialNumber']?.toString(),
      preserveExisting: preserveExisting,
      upperCase: true,
    );
    _setControllerText(
      chassis,
      trailer['chassisNumber']?.toString(),
      preserveExisting: preserveExisting,
      upperCase: true,
    );
    _setControllerText(
      year,
      trailer['yearManufactured']?.toString(),
      preserveExisting: preserveExisting,
    );
  }

  void _applySelectedEquipment({bool preserveExisting = false}) {
    final id = _selectedEquipmentId;
    if (id == null) return;
    Map<String, dynamic>? row;
    for (final e in _equipments) {
      if (e['id']?.toString() == id) {
        row = e;
        break;
      }
    }
    if (row == null) return;

    _setControllerText(
      _make,
      row['make']?.toString(),
      preserveExisting: preserveExisting,
    );
    _setControllerText(
      _model,
      row['model']?.toString(),
      preserveExisting: preserveExisting,
    );
    _setControllerText(
      _chassis,
      row['chassisNumber']?.toString(),
      preserveExisting: preserveExisting,
      upperCase: true,
    );
    _setControllerText(
      _year,
      row['yearManufactured']?.toString(),
      preserveExisting: preserveExisting,
    );
    _setControllerText(
      _company,
      row['companyName']?.toString(),
      preserveExisting: preserveExisting,
    );

    final trailerOne = row['trailerOne'];
    final trailerTwo = row['trailerTwo'];
    final oneMap =
        trailerOne is Map<String, dynamic> ? trailerOne : null;
    final twoMap =
        trailerTwo is Map<String, dynamic> ? trailerTwo : null;

    if (!preserveExisting) {
      if (twoMap != null) {
        _trailerCount = 2;
        _applyTrailerFromRegistry(
          oneMap,
          plate: _trailer1,
          customs: _trailer1Customs,
          chassis: _trailer1Chassis,
          year: _trailer1Year,
          preserveExisting: false,
        );
        _applyTrailerFromRegistry(
          twoMap,
          plate: _trailer2,
          customs: _trailer2Customs,
          chassis: _trailer2Chassis,
          year: _trailer2Year,
          preserveExisting: false,
        );
      } else if (oneMap != null) {
        _trailerCount = 1;
        _clearTrailerSlot(
          plate: _trailer2,
          customs: _trailer2Customs,
          chassis: _trailer2Chassis,
          year: _trailer2Year,
        );
        _applyTrailerFromRegistry(
          oneMap,
          plate: _trailer1,
          customs: _trailer1Customs,
          chassis: _trailer1Chassis,
          year: _trailer1Year,
          preserveExisting: false,
        );
      } else {
        _trailerCount = 0;
        _clearTrailerSlot(
          plate: _trailer1,
          customs: _trailer1Customs,
          chassis: _trailer1Chassis,
          year: _trailer1Year,
        );
        _clearTrailerSlot(
          plate: _trailer2,
          customs: _trailer2Customs,
          chassis: _trailer2Chassis,
          year: _trailer2Year,
        );
      }
      return;
    }

    if (_trailerCount == 0) {
      if (twoMap != null) {
        _trailerCount = 2;
        _applyTrailerFromRegistry(
          oneMap,
          plate: _trailer1,
          customs: _trailer1Customs,
          chassis: _trailer1Chassis,
          year: _trailer1Year,
          preserveExisting: true,
        );
        _applyTrailerFromRegistry(
          twoMap,
          plate: _trailer2,
          customs: _trailer2Customs,
          chassis: _trailer2Chassis,
          year: _trailer2Year,
          preserveExisting: true,
        );
      } else if (oneMap != null) {
        _trailerCount = 1;
        _applyTrailerFromRegistry(
          oneMap,
          plate: _trailer1,
          customs: _trailer1Customs,
          chassis: _trailer1Chassis,
          year: _trailer1Year,
          preserveExisting: true,
        );
      }
    } else if (_trailerCount >= 1) {
      _applyTrailerFromRegistry(
        oneMap,
        plate: _trailer1,
        customs: _trailer1Customs,
        chassis: _trailer1Chassis,
        year: _trailer1Year,
        preserveExisting: true,
      );
    }
    if (_trailerCount >= 2) {
      _applyTrailerFromRegistry(
        twoMap,
        plate: _trailer2,
        customs: _trailer2Customs,
        chassis: _trailer2Chassis,
        year: _trailer2Year,
        preserveExisting: true,
      );
    }
  }

  Future<void> _continue() async {
    final equipmentId = _selectedEquipmentId;
    if (equipmentId == null || equipmentId.isEmpty) {
      _showAlert('Толгой машин сонгоно уу', background: Colors.orange.shade800);
      return;
    }
    if (_route == null || _route!.isEmpty) {
      setState(() => _routeError = 'Чиглэл сонгоно уу');
      _scrollToRoute();
      _showAlert('Чиглэл сонгоно уу', background: Colors.orange.shade800);
      return;
    }
    setState(() => _routeError = null);

    Map<String, dynamic>? selectedEquipment;
    for (final row in _equipments) {
      if (row['id']?.toString() == equipmentId) {
        selectedEquipment = row;
        break;
      }
    }
    final plate =
        (selectedEquipment?['plateNumber'] ?? '')
            .toString()
            .trim()
            .toUpperCase();
    if (plate.isEmpty) {
      _showAlert('Сонгосон техник буруу байна', background: Colors.red.shade800);
      return;
    }

    final meta = await InspectionApi.checklistReferenceMeta(equipmentId);

    // Clear unused trailer slots when count is lower.
    final t1Plate =
        _trailerCount >= 1 ? _trailer1.text.trim().toUpperCase() : '';
    final t1Customs =
        _trailerCount >= 1 ? _trailer1Customs.text.trim().toUpperCase() : '';
    final t1Chassis =
        _trailerCount >= 1 ? _trailer1Chassis.text.trim().toUpperCase() : '';
    final t1Year = _trailerCount >= 1 ? _trailer1Year.text.trim() : '';
    final t2Plate =
        _trailerCount >= 2 ? _trailer2.text.trim().toUpperCase() : '';
    final t2Customs =
        _trailerCount >= 2 ? _trailer2Customs.text.trim().toUpperCase() : '';
    final t2Chassis =
        _trailerCount >= 2 ? _trailer2Chassis.text.trim().toUpperCase() : '';
    final t2Year = _trailerCount >= 2 ? _trailer2Year.text.trim() : '';
    final giving = _driverById(_driverId);
    final taking = _driverById(_receiverId);

    if (_trailerCount >= 1 && t1Plate.isEmpty) {
      _showAlert('Чиргүүл 1-ийн дугаар оруулна уу', background: Colors.orange.shade800);
      return;
    }
    if (_trailerCount >= 2 && t2Plate.isEmpty) {
      _showAlert('Чиргүүл 2-ийн дугаар оруулна уу', background: Colors.orange.shade800);
      return;
    }

    final s =
        widget.session
          ..kind = _kind
          ..tractorEquipmentId = equipmentId
          ..tractorPlate = plate
          ..tractorMake = _make.text.trim()
          ..tractorModel = _model.text.trim()
          ..chassisNumber = _chassis.text.trim().toUpperCase()
          ..odometerKm = _km.text.trim()
          ..manufactureYear = _year.text.trim()
          ..companyName = _company.text.trim()
          ..trailer1Plate = t1Plate
          ..trailer1Customs = t1Customs
          ..trailer1Chassis = t1Chassis
          ..trailer1Year = t1Year
          ..trailer2Plate = t2Plate
          ..trailer2Customs = t2Customs
          ..trailer2Chassis = t2Chassis
          ..trailer2Year = t2Year
          ..driverId = giving?['id']?.toString() ?? ''
          ..driverName = giving == null ? '' : _driverFullName(giving)
          ..driverPhone = giving == null ? '' : _driverPhone(giving)
          ..receiverId = taking?['id']?.toString() ?? ''
          ..receiverName = taking == null ? '' : _driverFullName(taking)
          ..receiverPhone = taking == null ? '' : _driverPhone(taking)
          ..mechanicName = _mechanic.text.trim()
          ..managerName = _manager.text.trim()
          ..comment = _comment.text.trim()
          ..checklistReferenceImages = meta.images
          ..checklistReferenceComments = meta.comments
          ..route = _route!;

    if (!mounted) return;
    Navigator.pop(context, s);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              title: 'Техник хүлээлцэх · мэдээлэл',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Text(
                    'Хүлээлцэх төрөл',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children:
                        HandoverKind.values.map((k) {
                          final selected = _kind == k;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: k != HandoverKind.returnYard ? 8 : 0,
                              ),
                              child: _KindTile(
                                kind: k,
                                selected: selected,
                                onTap: () => setState(() => _kind = k),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _SectionCard(
                    title: 'Толгой машин',
                    subtitle: 'Техникийн үзүүлэлт · марк, дугаар, км, он',
                    icon: Icons.local_shipping_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _EquipmentPicker(
                          loading: _loadingEquipment,
                          equipment: _equipments,
                          selectedId: _selectedEquipmentId,
                          onChanged: (id) => setState(() {
                            _selectedEquipmentId = id;
                            _applySelectedEquipment(preserveExisting: false);
                          }),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.neon.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.neon.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 16,
                                color: AppTheme.neon,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Хүлээлцсэн огноо: ${DateTime.now().year}.${DateTime.now().month.toString().padLeft(2, '0')}.${DateTime.now().day.toString().padLeft(2, '0')}',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _LabeledInput(
                                label: 'Марк',
                                controller: _make,
                                hint: 'Ж: HOWO',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _LabeledInput(
                                label: 'Модель',
                                controller: _model,
                                hint: 'Ж: A7',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _LabeledInput(
                          label: 'Арал №',
                          controller: _chassis,
                          hint: 'Chassis / VIN',
                          caps: true,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _LabeledInput(
                                label: 'Километрын заалт',
                                controller: _km,
                                hint: 'Км',
                                keyboard: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _LabeledInput(
                                label: 'Үйлдвэрлэсэн он',
                                controller: _year,
                                hint: 'Ж: 2023',
                                keyboard: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _LabeledInput(
                          label: 'Байгууллага',
                          controller: _company,
                          hint: 'Компанийн нэр',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Чиргүүл',
                    subtitle:
                        _trailerCount == 0
                            ? 'Чиргүүлгүй бол шууд үргэлжлүүлнэ'
                            : '$_trailerCount чиргүүл бүртгэгдсэн',
                    icon: Icons.rv_hookup_rounded,
                    child: Column(
                      children: [
                        if (_trailerCount >= 1)
                          _TrailerEditor(
                            index: 1,
                            plate: _trailer1,
                            customs: _trailer1Customs,
                            chassis: _trailer1Chassis,
                            year: _trailer1Year,
                            onRemove: () => setState(() {
                              if (_trailerCount == 2) {
                                // Drop trailer 2, keep trailer 1
                                _trailerCount = 1;
                              } else {
                                _trailerCount = 0;
                                _trailer1.clear();
                                _trailer1Customs.clear();
                                _trailer1Chassis.clear();
                                _trailer1Year.clear();
                              }
                            }),
                          ),
                        if (_trailerCount >= 2) ...[
                          const SizedBox(height: 12),
                          _TrailerEditor(
                            index: 2,
                            plate: _trailer2,
                            customs: _trailer2Customs,
                            chassis: _trailer2Chassis,
                            year: _trailer2Year,
                            onRemove: () => setState(() {
                              _trailerCount = 1;
                              _trailer2.clear();
                              _trailer2Customs.clear();
                              _trailer2Chassis.clear();
                              _trailer2Year.clear();
                            }),
                          ),
                        ],
                        if (_trailerCount < 2) ...[
                          if (_trailerCount > 0) const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () => setState(() {
                                _trailerCount += 1;
                              }),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.neon,
                                side: BorderSide(
                                  color: AppTheme.neon.withValues(alpha: 0.5),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 20),
                              label: Text(
                                _trailerCount == 0
                                    ? 'Чиргүүл нэмэх'
                                    : 'Чиргүүл 2 нэмэх',
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Чиглэл · хүлээлцсэн ажилтан',
                    subtitle: 'Жолооч, механик, менежер',
                    icon: Icons.people_alt_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FieldLabel('Чиглэл'),
                        const SizedBox(height: 8),
                        KeyedSubtree(
                          key: _routeKey,
                          child: _DropdownShell(
                            error: _routeError != null,
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: _route,
                                dropdownColor: AppTheme.cardBg,
                                hint: Text(
                                  'Сонгох…',
                                  style: GoogleFonts.nunito(
                                    color: AppTheme.mutedText,
                                  ),
                                ),
                                icon: Icon(
                                  Icons.expand_more,
                                  color: AppTheme.mutedText,
                                ),
                                items:
                                    _routes
                                        .map(
                                          (r) => DropdownMenuItem(
                                            value: r,
                                            child: Text(
                                              r,
                                              style: GoogleFonts.nunito(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                color: AppTheme.darkText,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (v) => setState(() {
                                  _route = v;
                                  _routeError = null;
                                }),
                              ),
                            ),
                          ),
                        ),
                        if (_routeError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _routeError!,
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        _DriverPicker(
                          label: 'Хүлээлгэн өгсөн жолооч',
                          hint: _loadingDrivers
                              ? 'Уншиж байна…'
                              : 'Жолооч сонгох…',
                          icon: Icons.person_outline_rounded,
                          drivers: _drivers,
                          selectedId: _driverId,
                          nameOf: _driverFullName,
                          phoneOf: _driverPhone,
                          onChanged: (id) => setState(() => _driverId = id),
                        ),
                        const SizedBox(height: 10),
                        _DriverPicker(
                          label: 'Хүлээн авсан жолооч',
                          hint: _loadingDrivers
                              ? 'Уншиж байна…'
                              : 'Жолооч сонгох…',
                          icon: Icons.handshake_outlined,
                          drivers: _drivers,
                          selectedId: _receiverId,
                          nameOf: _driverFullName,
                          phoneOf: _driverPhone,
                          onChanged: (id) => setState(() => _receiverId = id),
                        ),
                        const SizedBox(height: 10),
                        _LabeledInput(
                          label: 'Шалгах механик',
                          controller: _mechanic,
                          hint: 'Нэр',
                          icon: Icons.build_circle_outlined,
                        ),
                        const SizedBox(height: 10),
                        _LabeledInput(
                          label: 'Тээврийн менежер',
                          controller: _manager,
                          hint: 'Нэр',
                          icon: Icons.badge_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Тайлбар',
                    subtitle: 'Нэмэлт мэдээлэл, анхааруулга',
                    icon: Icons.notes_rounded,
                    child: _LabeledInput(
                      label: 'Тайлбар',
                      controller: _comment,
                      hint: 'Жишээ: шөнөний ээлж, онцгой нөхцөл…',
                      maxLines: 4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _continue,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.neon,
                        foregroundColor: AppTheme.onNeon,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Чеклист рүү орох',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppTheme.neon, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  const _TopBar({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: AppTheme.darkText,
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.neon,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _KindTile extends StatelessWidget {
  final HandoverKind kind;
  final bool selected;
  final VoidCallback onTap;

  const _KindTile({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.neon.withValues(alpha: 0.14) : AppTheme.cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.neon : AppTheme.borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                kind.icon,
                size: 22,
                color: selected ? AppTheme.neon : AppTheme.mutedText,
              ),
              const SizedBox(height: 6),
              Text(
                kind.labelMn,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppTheme.neon : AppTheme.darkText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: AppTheme.mutedText,
      ),
    );
  }
}

class _DropdownShell extends StatelessWidget {
  final Widget child;
  final bool error;
  const _DropdownShell({required this.child, this.error = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.screenBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: error ? Colors.redAccent : AppTheme.borderColor,
          width: error ? 1.5 : 1,
        ),
      ),
      child: child,
    );
  }
}

class _TrailerEditor extends StatelessWidget {
  final int index;
  final TextEditingController plate;
  final TextEditingController customs;
  final TextEditingController chassis;
  final TextEditingController year;
  final VoidCallback onRemove;

  const _TrailerEditor({
    required this.index,
    required this.plate,
    required this.customs,
    required this.chassis,
    required this.year,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.screenBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$index',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w900,
                    color: AppTheme.neon,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Чиргүүл $index',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Устгах',
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  color: AppTheme.mutedText,
                  size: 20,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _LabeledInput(
                  label: 'Гааль дугаар',
                  controller: customs,
                  hint: 'Гааль',
                  caps: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LabeledInput(
                  label: 'У/дугаар',
                  controller: plate,
                  hint: 'Улсын дугаар',
                  caps: true,
                  icon: Icons.rv_hookup_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LabeledInput(
                  label: 'Арал №',
                  controller: chassis,
                  hint: 'Арал',
                  caps: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LabeledInput(
                  label: 'Үйлдвэрлэсэн он',
                  controller: year,
                  hint: 'Он',
                  keyboard: TextInputType.number,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _equipmentPlate(Map<String, dynamic> row) {
  return (row['plateNumber'] ?? '').toString().trim();
}

String _equipmentMakeModel(Map<String, dynamic> row) {
  final make = (row['make'] ?? '').toString().trim();
  final model = (row['model'] ?? '').toString().trim();
  return '$make $model'.trim();
}

String _equipmentLabel(Map<String, dynamic> row) {
  final plate = _equipmentPlate(row);
  final rest = _equipmentMakeModel(row);
  if (plate.isEmpty && rest.isEmpty) return 'Техник';
  if (rest.isEmpty) return plate;
  if (plate.isEmpty) return rest;
  return '$plate · $rest';
}

class _EquipmentPicker extends StatelessWidget {
  final bool loading;
  final List<Map<String, dynamic>> equipment;
  final String? selectedId;
  final ValueChanged<String> onChanged;

  const _EquipmentPicker({
    required this.loading,
    required this.equipment,
    required this.selectedId,
    required this.onChanged,
  });

  Map<String, dynamic>? get _selected {
    if (selectedId == null || selectedId!.isEmpty) return null;
    for (final row in equipment) {
      if (row['id']?.toString() == selectedId) return row;
    }
    return null;
  }

  Future<void> _openPicker(BuildContext context) async {
    if (loading || equipment.isEmpty) return;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EquipmentSearchSheet(
        equipment: equipment,
        selectedId: selectedId,
      ),
    );
    if (chosen == null || chosen.isEmpty) return;
    onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final hint = loading
        ? 'Уншиж байна…'
        : equipment.isEmpty
            ? 'Техник олдсонгүй'
            : 'Улсын дугаараар сонгох…';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Техник сонгох'),
        const SizedBox(height: 8),
        Material(
          color: AppTheme.screenBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: loading ? null : () => _openPicker(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selected == null ? hint : _equipmentLabel(selected),
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: selected == null
                            ? AppTheme.mutedText
                            : AppTheme.darkText,
                      ),
                    ),
                  ),
                  Icon(
                    loading ? Icons.hourglass_empty_rounded : Icons.search,
                    color: AppTheme.mutedText,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EquipmentSearchSheet extends StatefulWidget {
  final List<Map<String, dynamic>> equipment;
  final String? selectedId;

  const _EquipmentSearchSheet({
    required this.equipment,
    required this.selectedId,
  });

  @override
  State<_EquipmentSearchSheet> createState() => _EquipmentSearchSheetState();
}

class _EquipmentSearchSheetState extends State<_EquipmentSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final rows = widget.equipment.where((row) {
      if (q.isEmpty) return true;
      final plate = _equipmentPlate(row).toLowerCase();
      final makeModel = _equipmentMakeModel(row).toLowerCase();
      return plate.contains(q) || makeModel.contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Техник сонгох',
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                textCapitalization: TextCapitalization.characters,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkText,
                ),
                decoration: InputDecoration(
                  hintText: 'Улсын дугаар хайх…',
                  hintStyle: GoogleFonts.nunito(color: AppTheme.mutedText),
                  prefixIcon: Icon(Icons.search, color: AppTheme.mutedText),
                  filled: true,
                  fillColor: AppTheme.screenBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.neon, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Text(
                          widget.equipment.isEmpty
                              ? 'Техник олдсонгүй'
                              : 'Хайлтад тохирох техник алга',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: AppTheme.borderColor,
                        ),
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final id = row['id']?.toString() ?? '';
                          final selected = id == widget.selectedId;
                          final makeModel = _equipmentMakeModel(row);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.local_shipping_outlined,
                              color: selected
                                  ? AppTheme.neon
                                  : AppTheme.mutedText,
                            ),
                            title: Text(
                              _equipmentPlate(row).isEmpty
                                  ? _equipmentLabel(row)
                                  : _equipmentPlate(row),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkText,
                              ),
                            ),
                            subtitle: makeModel.isEmpty
                                ? null
                                : Text(
                                    makeModel,
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.mutedText,
                                    ),
                                  ),
                            onTap: id.isEmpty
                                ? null
                                : () => Navigator.pop(context, id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverPicker extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final List<Map<String, dynamic>> drivers;
  final String? selectedId;
  final String Function(Map<String, dynamic>) nameOf;
  final String Function(Map<String, dynamic>) phoneOf;
  final ValueChanged<String?> onChanged;

  const _DriverPicker({
    required this.label,
    required this.hint,
    required this.icon,
    required this.drivers,
    required this.selectedId,
    required this.nameOf,
    required this.phoneOf,
    required this.onChanged,
  });

  Map<String, dynamic>? get _selected {
    if (selectedId == null || selectedId!.isEmpty) return null;
    for (final row in drivers) {
      if (row['id']?.toString() == selectedId) return row;
    }
    return null;
  }

  Future<void> _openPicker(BuildContext context) async {
    final chosen = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _DriverSearchSheet(
        title: label,
        drivers: drivers,
        selectedId: selectedId,
        nameOf: nameOf,
        phoneOf: phoneOf,
      ),
    );
    if (chosen == null) return;
    onChanged(chosen.isEmpty ? null : chosen);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final phone = selected == null ? '' : phoneOf(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        const SizedBox(height: 6),
        Material(
          color: AppTheme.screenBg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => _openPicker(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Row(
                children: [
                  Icon(icon, color: AppTheme.neon, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      selected == null ? hint : nameOf(selected),
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: selected == null
                            ? AppTheme.mutedText
                            : AppTheme.darkText,
                      ),
                    ),
                  ),
                  Icon(Icons.expand_more, color: AppTheme.mutedText),
                ],
              ),
            ),
          ),
        ),
        if (phone.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.phone_outlined, size: 16, color: AppTheme.neon),
              const SizedBox(width: 6),
              Text(
                phone,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkText,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DriverSearchSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> drivers;
  final String? selectedId;
  final String Function(Map<String, dynamic>) nameOf;
  final String Function(Map<String, dynamic>) phoneOf;

  const _DriverSearchSheet({
    required this.title,
    required this.drivers,
    required this.selectedId,
    required this.nameOf,
    required this.phoneOf,
  });

  @override
  State<_DriverSearchSheet> createState() => _DriverSearchSheetState();
}

class _DriverSearchSheetState extends State<_DriverSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final rows = widget.drivers.where((row) {
      if (q.isEmpty) return true;
      final name = widget.nameOf(row).toLowerCase();
      final phone = widget.phoneOf(row).toLowerCase();
      final code = (row['code'] ?? '').toString().toLowerCase();
      return name.contains(q) || phone.contains(q) || code.contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkText,
                ),
                decoration: InputDecoration(
                  hintText: 'Нэр, утас хайх…',
                  hintStyle: GoogleFonts.nunito(color: AppTheme.mutedText),
                  prefixIcon: Icon(Icons.search, color: AppTheme.mutedText),
                  filled: true,
                  fillColor: AppTheme.screenBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.neon, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Сонголт арилгах',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.mutedText,
                  ),
                ),
                onTap: () => Navigator.pop(context, ''),
              ),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Text(
                          widget.drivers.isEmpty
                              ? 'Жолооч олдсонгүй'
                              : 'Хайлтад тохирох жолооч алга',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: AppTheme.borderColor,
                        ),
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final id = row['id']?.toString() ?? '';
                          final phone = widget.phoneOf(row);
                          final selected = id == widget.selectedId;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.person_outline_rounded,
                              color: selected
                                  ? AppTheme.neon
                                  : AppTheme.mutedText,
                            ),
                            title: Text(
                              widget.nameOf(row),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkText,
                              ),
                            ),
                            subtitle: Text(
                              phone.isEmpty ? 'Утас бүртгэгдээгүй' : phone,
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.mutedText,
                              ),
                            ),
                            onTap: () => Navigator.pop(context, id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final bool caps;
  final TextInputType? keyboard;
  final int? maxLines;

  const _LabeledInput({
    required this.label,
    required this.controller,
    required this.hint,
    this.icon,
    this.caps = false,
    this.keyboard,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          maxLines: maxLines,
          minLines: maxLines != null && maxLines! > 1 ? 3 : 1,
          textCapitalization:
              caps ? TextCapitalization.characters : TextCapitalization.none,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: AppTheme.darkText,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.nunito(
              color: AppTheme.mutedText,
              fontSize: 13,
            ),
            prefixIcon:
                icon == null
                    ? null
                    : Icon(icon, color: AppTheme.neon, size: 20),
            filled: true,
            fillColor: AppTheme.screenBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.neon, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
