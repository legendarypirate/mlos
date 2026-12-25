import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/realtime_socket.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/hero_header.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/gps_live_models.dart';
import '../data/gps_live_repository.dart';

class GpsLiveScreen extends StatefulWidget {
  const GpsLiveScreen({
    super.key,
    this.repository = const GpsLiveRepository(),
    this.showBack = false,
  });

  final GpsLiveRepository repository;
  final bool showBack;

  @override
  State<GpsLiveScreen> createState() => _GpsLiveScreenState();
}

class _GpsLiveScreenState extends State<GpsLiveScreen> {
  static const _ulaanbaatar = LatLng(47.9184, 106.9177);

  final _mapController = MapController();
  final _searchCtrl = TextEditingController();

  List<GpsLiveVehicle> _vehicles = const [];
  String? _selectedId;
  bool _permLoading = true;
  bool _canAccess = false;
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;
  VoidCallback? _unsubGps;

  @override
  void initState() {
    super.initState();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    final can = await ApiClient.hasExactPermission('gps.live');
    if (!mounted) return;
    if (!can) {
      setState(() {
        _permLoading = false;
        _canAccess = false;
        _loading = false;
      });
      return;
    }
    setState(() {
      _permLoading = false;
      _canAccess = true;
    });
    _pollTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _refreshPositions(),
    );
    _unsubGps = RealtimeSocket.instance.subscribeGpsLive(_onSocketPosition);
    await _load(initial: true);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _unsubGps?.call();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    if (initial) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final fleet = await widget.repository.fetchLiveFleet();
      if (!mounted) return;
      setState(() {
        _vehicles = fleet;
        _loading = false;
        _error = null;
      });
      if (initial) _fitVehicles(fleet);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _refreshPositions() async {
    if (_vehicles.isEmpty) return;
    try {
      final positions = await widget.repository.fetchPositions();
      if (!mounted) return;
      setState(() {
        _vehicles = GpsLiveRepository.mergeFleetPositions(_vehicles, positions);
      });
    } catch (_) {}
  }

  void _onSocketPosition(Map<String, dynamic> raw) {
    final pos = GpsLivePosition.fromJson(raw);
    if (pos.vehicleId.isEmpty) return;
    setState(() {
      _vehicles = [
        for (final row in _vehicles)
          row.equipmentId == pos.vehicleId ? row.withPosition(pos) : row,
      ];
    });
  }

  GpsLiveVehicle? get _selected {
    final id = _selectedId;
    if (id == null) return null;
    for (final v in _vehicles) {
      if (v.equipmentId == id) return v;
    }
    return null;
  }

  void _fitVehicles(List<GpsLiveVehicle> fleet) {
    final points = [
      for (final v in fleet)
        if (v.point != null) v.point!,
    ];
    if (points.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (points.length == 1) {
        _mapController.move(points.first, 14);
        return;
      }
      final bounds = LatLngBounds.fromPoints(points);
      _mapController.fitCamera(
        CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(48)),
      );
    });
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    final next = (camera.zoom + delta).clamp(3.0, 18.0);
    _mapController.move(camera.center, next);
  }

  void _selectVehicle(GpsLiveVehicle vehicle, {bool moveMap = true}) {
    setState(() => _selectedId = vehicle.equipmentId);
    final point = vehicle.point;
    if (moveMap && point != null) {
      _mapController.move(point, 15);
    }
  }

  Future<void> _openVehicleList() async {
    final selected = await showModalBottomSheet<GpsLiveVehicle>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder:
          (context) => _VehicleListSheet(
            vehicles: _vehicles,
            selectedId: _selectedId,
            searchCtrl: _searchCtrl,
            onQueryChanged: () => setState(() {}),
          ),
    );
    if (selected == null || !mounted) return;
    _selectVehicle(selected);
  }

  int _count(GpsLiveStatus status) =>
      _vehicles.where((v) => v.status == status).length;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    if (_permLoading) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'GPS', showBack: widget.showBack),
              Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.accent),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_canAccess) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'GPS', showBack: widget.showBack),
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title:
                        'GPS байршил харах эрх олгогдоогүй байна.\nАдмин Roles → Mobile permissions-оос «GPS байршил»-ыг тохируулна уу.',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: 'GPS',
              showBack: widget.showBack,
              trailing: HeroCircleButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Шинэчлэх',
                onPressed: () => _load(initial: true),
              ),
            ),
            if (_error != null)
              _banner(_error!, icon: Icons.error_outline_rounded, error: true)
            else if (!_loading)
              _banner(
                _vehicles.isEmpty
                    ? 'GPS холболт байхгүй. Эхлээд төхөөрөмж синк хийгээд техниктэй холбоно.'
                    : 'GPS live · ${_vehicles.length} техник',
                icon: _vehicles.isEmpty
                    ? Icons.gps_off_rounded
                    : Icons.gps_fixed_rounded,
              ),
            _statusRow(),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _ulaanbaatar,
                      initialZoom: 6,
                      // Shown before tiles load: dimmed like them in dark.
                      backgroundColor: _dimInDark(_mapBackground),
                      onTap: (_, _) => setState(() => _selectedId = null),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.hbcust.customer',
                        // Dark: dim only the tiles; markers, buttons and
                        // the credit are drawn above and stay clear.
                        tileBuilder: AppTheme.isDark ? _dimTile : null,
                      ),
                      MarkerLayer(markers: _markers),
                    ],
                  ),
                  if (_loading)
                    Center(
                      child: CircularProgressIndicator(color: AppTheme.accent),
                    ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      children: [
                        _mapChip(
                          icon: Icons.add,
                          tooltip: 'Томруулах',
                          onTap: () => _zoomBy(1),
                        ),
                        const SizedBox(height: 8),
                        _mapChip(
                          icon: Icons.remove,
                          tooltip: 'Жижигрүүлэх',
                          onTap: () => _zoomBy(-1),
                        ),
                        const SizedBox(height: 8),
                        _mapChip(
                          icon: Icons.fit_screen_rounded,
                          tooltip: 'Бүгдийг харах',
                          onTap: () => _fitVehicles(_vehicles),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16 + MediaQuery.paddingOf(context).bottom,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: _mapCredit(),
                        ),
                        const SizedBox(height: 8),
                        if (_selected != null) _selectedCard(_selected!),
                        const SizedBox(height: 8),
                        MainButton(
                          label: 'Төхөөрөмж (${_vehicles.length})',
                          icon: Icons.list_alt_rounded,
                          onPressed:
                              _vehicles.isEmpty ? null : _openVehicleList,
                        ),
                      ],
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

  /// flutter_map's own default map background (before tiles load).
  static const Color _mapBackground = Color(0xFFE0E0E0);

  /// Black at 35% over map tiles in dark mode.
  static final Color _tileDim = Colors.black.withValues(alpha: 0.35);

  static Color _dimInDark(Color c) =>
      AppTheme.isDark ? Color.alphaBlend(_tileDim, c) : c;

  static Widget _dimTile(BuildContext context, Widget tile, TileImage _) =>
      ColorFiltered(
        colorFilter: ColorFilter.mode(_tileDim, BlendMode.srcATop),
        child: tile,
      );

  /// OpenStreetMap tile credit. Sits above the bottom card and button, so it
  /// never covers them; its own background keeps it readable on any tile.
  Widget _mapCredit() {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.card.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.line),
        ),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppTheme.text,
          ),
        ),
      ),
    );
  }

  List<Marker> get _markers {
    return [
      for (final vehicle in _vehicles)
        if (vehicle.point != null)
          Marker(
            point: vehicle.point!,
            width: 36,
            height: 36,
            child: GestureDetector(
              onTap: () => _selectVehicle(vehicle, moveMap: false),
              child: Transform.rotate(
                angle: (vehicle.position?.heading ?? 0) * 3.1415926535 / 180,
                child: Icon(
                  Icons.navigation_rounded,
                  color: gpsStatusColor(vehicle.status),
                  size: vehicle.equipmentId == _selectedId ? 34 : 28,
                ),
              ),
            ),
          ),
    ];
  }

  Widget _statusRow() {
    final cards = [
      ('Нийт', _vehicles.length, AppTheme.ok),
      for (final st in GpsLiveStatus.values)
        (gpsStatusLabel(st), _count(st), gpsStatusColor(st)),
    ];
    return SizedBox(
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final card = cards[i];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppTheme.segmentBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                // Status colour as a dot; the number stays text colour so
                // it is readable on dark too.
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: card.$3,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${card.$2}',
                  style: GoogleFonts.onest(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                    fontSize: 17,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  card.$1,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _selectedCard(GpsLiveVehicle vehicle) {
    final status = vehicle.status;
    return Material(
      color: AppTheme.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppTheme.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showDetail(vehicle),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: gpsStatusColor(status),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.plateNumber.isEmpty
                          ? vehicle.title
                          : vehicle.plateNumber,
                      style: GoogleFonts.onest(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${gpsStatusLabel(status)} · ${(vehicle.position?.speed ?? 0).round()} км/ц · ${formatGpsAgo(vehicle.lastUpdateSec)}',
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => setState(() => _selectedId = null),
                icon: Icon(Icons.close, color: AppTheme.muted, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(GpsLiveVehicle vehicle) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final pos = vehicle.position;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 14),
                  Text(
                    vehicle.title,
                    style: GoogleFonts.onest(
                      fontWeight: FontWeight.w800,
                      fontSize: 19,
                      color: AppTheme.text,
                    ),
                  ),
                  Text(
                    vehicle.plateNumber,
                    style: GoogleFonts.onest(fontSize: 15, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  _metric('Төлөв', gpsStatusLabel(vehicle.status)),
                  _metric('Хурд', '${(pos?.speed ?? 0).round()} км/ц'),
                  _metric('Жолооч', vehicle.driverName),
                  _metric(
                    'Түлш',
                    pos?.fuelPercent == null
                        ? '—'
                        : '${pos!.fuelPercent!.round()}%',
                  ),
                  _metric(
                    'ACC',
                    pos?.accOn == null
                        ? '—'
                        : (pos!.accOn! ? 'Ассан' : 'Унтсан'),
                  ),
                  _metric('Шинэчлэлт', formatGpsAgo(vehicle.lastUpdateSec)),
                  const SizedBox(height: 12),
                  Text(
                    vehicle.address,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      color: AppTheme.text,
                      height: 1.4,
                    ),
                  ),
                  if (vehicle.isOverspeed) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.speed_rounded, color: AppTheme.danger, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Хурд хэтрүүлсэн: ${(pos?.speed ?? 0).round()} км/ц (хязгаар $gpsOverspeedLimitKmh)',
                            style: GoogleFonts.onest(
                              fontSize: 15,
                              color: AppTheme.danger,
                              fontWeight: FontWeight.w700,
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
        );
      },
    );
  }

  Widget _metric(String label, String value) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.onest(fontSize: 15, color: AppTheme.muted),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.onest(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(String text, {required IconData icon, bool error = false}) {
    final color = error ? AppTheme.danger : AppTheme.muted;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: error ? AppTheme.danger : AppTheme.ok),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.onest(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: error ? color : AppTheme.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapChip({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    final chip = Material(
      color: AppTheme.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.controlBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, size: 22, color: AppTheme.text),
        ),
      ),
    );
    if (tooltip == null) return chip;
    return Tooltip(message: tooltip, child: chip);
  }

}

/// Map/status colours carry meaning and stay fixed (moving is blue so it never
/// reads as the red alarm).
Color gpsStatusColor(GpsLiveStatus status) {
  switch (status) {
    case GpsLiveStatus.moving:
      return AppTheme.gpsMoving;
    case GpsLiveStatus.idle:
      return const Color(0xFFF59E0B);
    case GpsLiveStatus.alarm:
      return const Color(0xFFEF4444);
    case GpsLiveStatus.offline:
      return AppTheme.muted;
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppTheme.controlBorder,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}

class _VehicleListSheet extends StatefulWidget {
  const _VehicleListSheet({
    required this.vehicles,
    required this.selectedId,
    required this.searchCtrl,
    required this.onQueryChanged,
  });

  final List<GpsLiveVehicle> vehicles;
  final String? selectedId;
  final TextEditingController searchCtrl;
  final VoidCallback onQueryChanged;

  @override
  State<_VehicleListSheet> createState() => _VehicleListSheetState();
}

class _VehicleListSheetState extends State<_VehicleListSheet> {
  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final q = widget.searchCtrl.text.trim().toLowerCase();
    final items =
        q.isEmpty
            ? widget.vehicles
            : widget.vehicles.where((v) {
              return v.title.toLowerCase().contains(q) ||
                  v.plateNumber.toLowerCase().contains(q) ||
                  v.driverName.toLowerCase().contains(q);
            }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, controller) {
        return Column(
          children: [
            const SizedBox(height: 10),
            const _SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: TextField(
                controller: widget.searchCtrl,
                onChanged: (_) {
                  widget.onQueryChanged();
                  setState(() {});
                },
                style: appInputTextStyle,
                decoration: appInputDecoration(
                  hint: 'Улсын дугаар, нэрээр хайх…',
                  prefixIcon: const Icon(Icons.search, size: 22),
                ),
              ),
            ),
            Expanded(
              child:
                  items.isEmpty
                      ? const Center(
                        child: EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Ажилтан / техник олдсонгүй',
                        ),
                      )
                      : ListView.builder(
                        controller: controller,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final v = items[i];
                          final selected = v.equipmentId == widget.selectedId;
                          return InkWell(
                            onTap: () => Navigator.pop(context, v),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 64),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: AppTheme.line),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.navigation_rounded,
                                    color: gpsStatusColor(v.status),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          v.plateNumber.isEmpty
                                              ? v.title
                                              : v.plateNumber,
                                          style: GoogleFonts.onest(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: selected
                                                ? AppTheme.accent
                                                : AppTheme.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${v.title} · ${gpsStatusLabel(v.status)} · ${(v.position?.speed ?? 0).round()} км/ц',
                                          style: GoogleFonts.onest(
                                            fontSize: 14,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      Icons.check_rounded,
                                      color: AppTheme.accent,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
            ),
          ],
        );
      },
    );
  }
}
