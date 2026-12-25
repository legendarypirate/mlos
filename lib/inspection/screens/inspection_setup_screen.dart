import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/license_plate.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';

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

  // Folding only hides fields; the controllers above live for the whole
  // screen, so nothing typed is lost.
  bool _vehicleOpen = false;
  final Set<int> _trailerOpen = {};

  /// Trailers whose plate input stays open on top (a plate is still missing,
  /// or was when the block was shown), so a missing plate is never folded.
  final Set<int> _trailerPlateOpen = {};

  void _showAlert(String message, {Color? background}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.onest(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: background ?? AppTheme.snackBg,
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

  String get _todayLabel =>
      'Хүлээлцсэн огноо: ${DateTime.now().year}.${DateTime.now().month.toString().padLeft(2, '0')}.${DateTime.now().day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: Column(
        children: [
          ScreenHeader(
            title: 'Шинэ хүлээлцэх',
            subtitle: _todayLabel,
            showBack: true,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                _Section(
                  children: [
                    const SectionTitle('Хүлээлцэх төрөл'),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final k in HandoverKind.values) ...[
                            if (k != HandoverKind.values.first)
                              const SizedBox(width: 10),
                            Expanded(
                              child: _KindTile(
                                kind: k,
                                selected: _kind == k,
                                onTap: () => setState(() => _kind = k),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                _Section(children: _truckSection()),
                _Section(children: _trailerSection()),
                _Section(children: _peopleSection()),
                _Section(
                  last: true,
                  children: [
                    LabeledTextField(
                      label: 'Тайлбар',
                      controller: _comment,
                      hint: 'Жишээ: шөнөний ээлж, онцгой нөхцөл…',
                      maxLines: 4,
                      minLines: 3,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: MainButton(label: 'Чеклист рүү орох', onPressed: _continue),
      ),
    );
  }

  List<Widget> _truckSection() {
    return [
      const SectionTitle('Толгой машин'),
      _EquipmentPicker(
        loading: _loadingEquipment,
        equipment: _equipments,
        selectedId: _selectedEquipmentId,
        make: _make,
        model: _model,
        year: _year,
        company: _company,
        onChanged: (id) => setState(() {
          _selectedEquipmentId = id;
          _applySelectedEquipment(preserveExisting: false);
        }),
      ),
      LabeledTextField(
        label: 'Километрын заалт',
        controller: _km,
        hint: 'Км',
        keyboardType: TextInputType.number,
      ),
      _FoldToggle(
        open: _vehicleOpen,
        closedLabel: 'Марк, арал, он засах',
        onTap: () => setState(() => _vehicleOpen = !_vehicleOpen),
      ),
      if (_vehicleOpen) ...[
        _pair(
          LabeledTextField(label: 'Марк', controller: _make, hint: 'Ж: HOWO'),
          LabeledTextField(label: 'Модель', controller: _model, hint: 'Ж: A7'),
        ),
        LabeledTextField(
          label: 'Арал №',
          controller: _chassis,
          hint: 'Chassis / VIN',
          caps: true,
        ),
        _pair(
          LabeledTextField(
            label: 'Үйлдвэрлэсэн он',
            controller: _year,
            hint: 'Ж: 2023',
            keyboardType: TextInputType.number,
          ),
          LabeledTextField(
            label: 'Байгууллага',
            controller: _company,
            hint: 'Компанийн нэр',
          ),
        ),
      ],
    ];
  }

  List<Widget> _trailerSection() {
    Widget block(int index) {
      final plate = index == 1 ? _trailer1 : _trailer2;
      if (plate.text.trim().isEmpty && !_trailerOpen.contains(index)) {
        _trailerPlateOpen.add(index);
      }
      return _TrailerBlock(
        index: index,
        plate: plate,
        customs: index == 1 ? _trailer1Customs : _trailer2Customs,
        chassis: index == 1 ? _trailer1Chassis : _trailer2Chassis,
        year: index == 1 ? _trailer1Year : _trailer2Year,
        plateOutside: _trailerPlateOpen.contains(index),
        open: _trailerOpen.contains(index),
        onToggle: () => setState(() {
          if (!_trailerOpen.remove(index)) _trailerOpen.add(index);
        }),
        onRemove: index == 1
            ? () => setState(() {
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
              })
            : () => setState(() {
                _trailerCount = 1;
                _trailer2.clear();
                _trailer2Customs.clear();
                _trailer2Chassis.clear();
                _trailer2Year.clear();
              }),
      );
    }

    return [
      const SectionTitle('Чиргүүл'),
      Text(
        _trailerCount == 0
            ? 'Чиргүүлгүй бол шууд үргэлжлүүлнэ'
            : '$_trailerCount чиргүүл бүртгэгдсэн',
        style: GoogleFonts.onest(
          fontSize: 14,
          height: 20 / 14,
          color: AppTheme.muted,
        ),
      ),
      if (_trailerCount >= 1) block(1),
      if (_trailerCount >= 2) block(2),
      if (_trailerCount < 2)
        SecondaryButton(
          height: 52,
          icon: Icons.add_rounded,
          label: _trailerCount == 0 ? 'Чиргүүл нэмэх' : 'Чиргүүл 2 нэмэх',
          onPressed: () => setState(() {
            _trailerCount += 1;
          }),
        ),
    ];
  }

  List<Widget> _peopleSection() {
    final driverHint = _loadingDrivers ? 'Уншиж байна…' : 'Жолооч сонгох…';
    return [
      const SectionTitle('Чиглэл, ажилтан'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Чиглэл'),
          const SizedBox(height: 6),
          KeyedSubtree(
            key: _routeKey,
            child: _DropdownShell(
              error: _routeError != null,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _route,
                  dropdownColor: AppTheme.card,
                  borderRadius: BorderRadius.circular(14),
                  hint: Text(
                    'Сонгох…',
                    style: GoogleFonts.onest(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.muted,
                    ),
                  ),
                  icon: Icon(
                    Icons.expand_more_rounded,
                    color: AppTheme.muted,
                  ),
                  items:
                      _routes
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(
                                r,
                                style: GoogleFonts.onest(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: AppTheme.text,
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
          if (_routeError != null) FieldError(_routeError!),
        ],
      ),
      _DriverPicker(
        label: 'Хүлээлгэн өгсөн жолооч',
        hint: driverHint,
        drivers: _drivers,
        selectedId: _driverId,
        nameOf: _driverFullName,
        phoneOf: _driverPhone,
        onChanged: (id) => setState(() => _driverId = id),
      ),
      _DriverPicker(
        label: 'Хүлээн авсан жолооч',
        hint: driverHint,
        drivers: _drivers,
        selectedId: _receiverId,
        nameOf: _driverFullName,
        phoneOf: _driverPhone,
        onChanged: (id) => setState(() => _receiverId = id),
      ),
      _pair(
        LabeledTextField(
          label: 'Шалгах механик',
          controller: _mechanic,
          hint: 'Нэр',
        ),
        LabeledTextField(
          label: 'Тээврийн менежер',
          controller: _manager,
          hint: 'Нэр',
        ),
      ),
    ];
  }
}

Widget _pair(Widget a, Widget b) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)],
  );
}

/// One block of the form: padding 20/22, a 1px line under it.
class _Section extends StatelessWidget {
  final List<Widget> children;
  final bool last;

  const _Section({required this.children, this.last = false});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 22),
      decoration:
          last
              ? null
              : BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.line)),
              ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: children,
      ),
    );
  }
}

/// "Марк, арал, он засах" / "Хураах" text button.
class _FoldToggle extends StatelessWidget {
  final bool open;
  final String closedLabel;
  final VoidCallback onTap;

  const _FoldToggle({
    required this.open,
    required this.closedLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        expanded: open,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.accent,
            minimumSize: const Size(0, 44),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            open ? 'Хураах' : closedLabel,
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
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
    AppTheme.watch(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppTheme.tint : AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppTheme.accent : AppTheme.line,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(kind.icon, size: 26, color: AppTheme.accent),
                  const SizedBox(height: 8),
                  Text(
                    kind.labelMn,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 18 / 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
    AppTheme.watch(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: error ? AppTheme.danger : AppTheme.controlBorder,
          width: 1.5,
        ),
      ),
      child: child,
    );
  }
}

/// One trailer: its plate (or the plate input while it is missing), the
/// remove button and the folded customs / chassis / year fields.
class _TrailerBlock extends StatelessWidget {
  final int index;
  final TextEditingController plate;
  final TextEditingController customs;
  final TextEditingController chassis;
  final TextEditingController year;
  final bool plateOutside;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  const _TrailerBlock({
    required this.index,
    required this.plate,
    required this.customs,
    required this.chassis,
    required this.year,
    required this.plateOutside,
    required this.open,
    required this.onToggle,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final plateField = LabeledTextField(
      label: 'У/дугаар',
      controller: plate,
      hint: 'Улсын дугаар',
      caps: true,
    );
    final customsField = LabeledTextField(
      label: 'Гааль дугаар',
      controller: customs,
      hint: 'Гааль',
      caps: true,
    );
    final chassisField = LabeledTextField(
      label: 'Арал №',
      controller: chassis,
      hint: 'Арал',
      caps: true,
    );
    final yearField = LabeledTextField(
      label: 'Үйлдвэрлэсэн он',
      controller: year,
      hint: 'Он',
      keyboardType: TextInputType.number,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          crossAxisAlignment:
              plateOutside ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Чиргүүл $index',
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 20 / 14,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (plateOutside)
                    plateField
                  else
                    ListenableBuilder(
                      listenable: plate,
                      builder: (context, _) {
                        final text = plate.text.trim().toUpperCase();
                        return text.isEmpty
                            ? Text(
                              'Улсын дугаар',
                              style: GoogleFonts.onest(
                                fontSize: 16,
                                color: AppTheme.muted,
                              ),
                            )
                            : LicensePlate(text, size: PlateSize.small);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Устгах',
              onPressed: onRemove,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.close_rounded, color: AppTheme.muted, size: 24),
            ),
          ],
        ),
        _FoldToggle(
          open: open,
          closedLabel: 'Гааль, арал, он нэмэх',
          onTap: onToggle,
        ),
        if (open) ...[
          if (plateOutside) ...[
            _pair(customsField, chassisField),
            _pair(yearField, const SizedBox.shrink()),
          ] else ...[
            _pair(plateField, customsField),
            _pair(chassisField, yearField),
          ],
        ],
      ],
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
  final TextEditingController make;
  final TextEditingController model;
  final TextEditingController year;
  final TextEditingController company;
  final ValueChanged<String> onChanged;

  const _EquipmentPicker({
    required this.loading,
    required this.equipment,
    required this.selectedId,
    required this.make,
    required this.model,
    required this.year,
    required this.company,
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
    AppTheme.watch(context);
    final selected = _selected;
    if (selected == null) {
      final hint = loading
          ? 'Уншиж байна…'
          : equipment.isEmpty
              ? 'Техник олдсонгүй'
              : 'Улсын дугаараар сонгох…';
      return PickerField(
        label: 'Техник сонгох',
        value: null,
        hint: hint,
        icon: loading ? Icons.hourglass_empty_rounded : Icons.search_rounded,
        onTap: loading ? null : () => _openPicker(context),
      );
    }
    final plate = _equipmentPlate(selected);
    return Semantics(
      button: true,
      label: 'Техник сонгох',
      child: Material(
        color: AppTheme.tint,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: loading ? null : () => _openPicker(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([make, model, year, company]),
                    builder: (context, _) {
                      final makeModel =
                          '${make.text.trim()} ${model.text.trim()}'.trim();
                      final y = year.text.trim();
                      final line = [
                        if (makeModel.isNotEmpty) makeModel,
                        if (y.isNotEmpty) '$y он',
                      ].join(', ');
                      final c = company.text.trim();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (plate.isNotEmpty)
                            LicensePlate(plate, size: PlateSize.large)
                          else
                            Text(
                              _equipmentLabel(selected),
                              style: GoogleFonts.onest(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.text,
                              ),
                            ),
                          if (line.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              line,
                              style: GoogleFonts.onest(
                                fontSize: 15,
                                height: 21 / 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.text,
                              ),
                            ),
                          ],
                          if (c.isNotEmpty)
                            Text(
                              c,
                              style: GoogleFonts.onest(
                                fontSize: 14,
                                height: 20 / 14,
                                color: AppTheme.muted,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.search_rounded, color: AppTheme.accent, size: 26),
              ],
            ),
          ),
        ),
      ),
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
    AppTheme.watch(context);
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
          left: 20,
          right: 20,
          top: 20,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Техник сонгох',
                style: GoogleFonts.onest(
                  fontSize: 19,
                  height: 26 / 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                textCapitalization: TextCapitalization.characters,
                style: appInputTextStyle,
                decoration: appInputDecoration(
                  hint: 'Улсын дугаар хайх…',
                  prefixIcon: Icon(Icons.search_rounded, color: AppTheme.muted),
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
                          style: GoogleFonts.onest(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.muted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: AppTheme.line,
                        ),
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final id = row['id']?.toString() ?? '';
                          final selected = id == widget.selectedId;
                          final makeModel = _equipmentMakeModel(row);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            minTileHeight: 56,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.local_shipping_outlined,
                              color: selected
                                  ? AppTheme.accent
                                  : AppTheme.muted,
                            ),
                            title: Text(
                              _equipmentPlate(row).isEmpty
                                  ? _equipmentLabel(row)
                                  : _equipmentPlate(row),
                              style: GoogleFonts.onest(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.text,
                              ),
                            ),
                            subtitle: makeModel.isEmpty
                                ? null
                                : Text(
                                    makeModel,
                                    style: GoogleFonts.onest(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.muted,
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
  final List<Map<String, dynamic>> drivers;
  final String? selectedId;
  final String Function(Map<String, dynamic>) nameOf;
  final String Function(Map<String, dynamic>) phoneOf;
  final ValueChanged<String?> onChanged;

  const _DriverPicker({
    required this.label,
    required this.hint,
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
    AppTheme.watch(context);
    final selected = _selected;
    return PickerField(
      label: label,
      value: selected == null ? null : nameOf(selected),
      subtitle: selected == null ? null : phoneOf(selected),
      hint: hint,
      onTap: () => _openPicker(context),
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
    AppTheme.watch(context);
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
          left: 20,
          right: 20,
          top: 20,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: GoogleFonts.onest(
                  fontSize: 19,
                  height: 26 / 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                style: appInputTextStyle,
                decoration: appInputDecoration(
                  hint: 'Нэр, утас хайх…',
                  prefixIcon: Icon(Icons.search_rounded, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: 48,
                title: Text(
                  'Сонголт арилгах',
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accent,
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
                          style: GoogleFonts.onest(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.muted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: AppTheme.line,
                        ),
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final id = row['id']?.toString() ?? '';
                          final phone = widget.phoneOf(row);
                          final selected = id == widget.selectedId;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            minTileHeight: 56,
                            leading: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.person_outline_rounded,
                              color: selected
                                  ? AppTheme.accent
                                  : AppTheme.muted,
                            ),
                            title: Text(
                              widget.nameOf(row),
                              style: GoogleFonts.onest(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.text,
                              ),
                            ),
                            subtitle: Text(
                              phone.isEmpty ? 'Утас бүртгэгдээгүй' : phone,
                              style: GoogleFonts.onest(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.muted,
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
