import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/realtime_socket.dart';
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
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
    if (_permLoading) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'GPS', showBack: widget.showBack),
              const Expanded(child: Center(child: CircularProgressIndicator())),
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
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'GPS байршил харах эрх олгогдоогүй байна.\nАдмин Roles → Mobile permissions-оос «GPS байршил»-ыг тохируулна уу.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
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
              trailing: IconButton(
                tooltip: 'Шинэчлэх',
                onPressed: () => _load(initial: true),
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              ),
            ),
            if (_error != null)
              _banner(
                _error!,
                color: const Color(0xFFB42318),
                bg: const Color(0x1AB42318),
              )
            else if (!_loading)
              _banner(
                _vehicles.isEmpty
                    ? 'GPS холболт байхгүй. Эхлээд төхөөрөмж синк хийгээд техниктэй холбоно.'
                    : 'GPS live · ${_vehicles.length} техник',
                color: _vehicles.isEmpty ? AppTheme.mutedText : AppTheme.ok,
                bg:
                    _vehicles.isEmpty
                        ? AppTheme.borderColor.withValues(alpha: 0.35)
                        : AppTheme.segmentBg,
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
                      onTap: (_, _) => setState(() => _selectedId = null),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.hbcust.customer',
                      ),
                      MarkerLayer(markers: _markers),
                    ],
                  ),
                  if (_loading)
                    const Center(child: CircularProgressIndicator()),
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
                    left: 12,
                    right: 12,
                    bottom: 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selected != null) _selectedCard(_selected!),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed:
                                _vehicles.isEmpty ? null : _openVehicleList,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.neon,
                              foregroundColor: AppTheme.onNeon,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.list_alt_rounded, size: 18),
                            label: Text(
                              'Төхөөрөмж (${_vehicles.length})',
                              style: GoogleFonts.onest(
                                fontWeight: FontWeight.w800,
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
          ],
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
                  color: _statusColor(vehicle.status),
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
      (
        gpsStatusLabel(GpsLiveStatus.moving),
        _count(GpsLiveStatus.moving),
        AppTheme.gpsMoving,
      ),
      (
        gpsStatusLabel(GpsLiveStatus.idle),
        _count(GpsLiveStatus.idle),
        const Color(0xFFF59E0B),
      ),
      (
        gpsStatusLabel(GpsLiveStatus.alarm),
        _count(GpsLiveStatus.alarm),
        const Color(0xFFEF4444),
      ),
      (
        gpsStatusLabel(GpsLiveStatus.offline),
        _count(GpsLiveStatus.offline),
        AppTheme.mutedText,
      ),
    ];
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final card = cards[i];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Row(
              children: [
                // Status colour as a dot; the number stays text colour so
                // it is readable on dark cards too.
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: card.$3,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${card.$2}',
                  style: GoogleFonts.onest(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  card.$1,
                  style: GoogleFonts.onest(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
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
      color: AppTheme.cardBg,
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showDetail(vehicle),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _statusColor(status),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.plateNumber.isEmpty
                          ? vehicle.title
                          : vehicle.plateNumber,
                      style: GoogleFonts.onest(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      '${gpsStatusLabel(status)} · ${(vehicle.position?.speed ?? 0).round()} км/ц · ${formatGpsAgo(vehicle.lastUpdateSec)}',
                      style: GoogleFonts.onest(
                        fontSize: 11,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _selectedId = null),
                icon: Icon(Icons.close, color: AppTheme.mutedText, size: 18),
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
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final pos = vehicle.position;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.title,
                  style: GoogleFonts.onest(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppTheme.darkText,
                  ),
                ),
                Text(
                  vehicle.plateNumber,
                  style: GoogleFonts.onest(color: AppTheme.mutedText),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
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
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  vehicle.address,
                  style: GoogleFonts.onest(
                    color: AppTheme.darkText,
                    height: 1.35,
                  ),
                ),
                if (vehicle.isOverspeed) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Хурд хэтрүүлсэн: ${(pos?.speed ?? 0).round()} км/ц (хязгаар $gpsOverspeedLimitKmh)',
                    style: GoogleFonts.onest(
                      color: const Color(0xFFEF4444),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metric(String label, String value) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.onest(fontSize: 11, color: AppTheme.mutedText),
          ),
          Text(
            value,
            style: GoogleFonts.onest(
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(String text, {required Color color, required Color bg}) {
    return Container(
      width: double.infinity,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(
        text,
        style: GoogleFonts.onest(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _mapChip({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    final chip = Material(
      color: AppTheme.cardBg,
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: AppTheme.darkText),
        ),
      ),
    );
    if (tooltip == null) return chip;
    return Tooltip(message: tooltip, child: chip);
  }

  Color _statusColor(GpsLiveStatus status) {
    switch (status) {
      case GpsLiveStatus.moving:
        return AppTheme.gpsMoving;
      case GpsLiveStatus.idle:
        return const Color(0xFFF59E0B);
      case GpsLiveStatus.alarm:
        return const Color(0xFFEF4444);
      case GpsLiveStatus.offline:
        return AppTheme.mutedText;
    }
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
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderColor,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: TextField(
                controller: widget.searchCtrl,
                onChanged: (_) {
                  widget.onQueryChanged();
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: 'Улсын дугаар, нэрээр хайх…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: AppTheme.screenBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                ),
              ),
            ),
            Expanded(
              child:
                  items.isEmpty
                      ? Center(
                        child: Text(
                          'Ажилтан / техник олдсонгүй',
                          style: GoogleFonts.onest(color: AppTheme.mutedText),
                        ),
                      )
                      : ListView.separated(
                        controller: controller,
                        itemCount: items.length,
                        separatorBuilder:
                            (_, _) =>
                                Divider(height: 1, color: AppTheme.borderColor),
                        itemBuilder: (_, i) {
                          final v = items[i];
                          final selected = v.equipmentId == widget.selectedId;
                          return ListTile(
                            selected: selected,
                            leading: Icon(
                              Icons.navigation_rounded,
                              color: _dot(v.status),
                            ),
                            title: Text(
                              v.plateNumber.isEmpty ? v.title : v.plateNumber,
                              style: GoogleFonts.onest(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkText,
                              ),
                            ),
                            subtitle: Text(
                              '${v.title} · ${gpsStatusLabel(v.status)} · ${(v.position?.speed ?? 0).round()} км/ц',
                              style: GoogleFonts.onest(
                                fontSize: 12,
                                color: AppTheme.mutedText,
                              ),
                            ),
                            onTap: () => Navigator.pop(context, v),
                          );
                        },
                      ),
            ),
          ],
        );
      },
    );
  }

  Color _dot(GpsLiveStatus status) {
    switch (status) {
      case GpsLiveStatus.moving:
        return AppTheme.gpsMoving;
      case GpsLiveStatus.idle:
        return const Color(0xFFF59E0B);
      case GpsLiveStatus.alarm:
        return const Color(0xFFEF4444);
      case GpsLiveStatus.offline:
        return AppTheme.mutedText;
    }
  }
}
