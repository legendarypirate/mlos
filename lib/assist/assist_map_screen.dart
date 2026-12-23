import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../color/color.dart';
import '../services/location_service.dart';
import 'assist_session.dart';
import 'widgets/call_review_sheet.dart';
import 'widgets/catalog_service_sheet.dart';
import 'widgets/confirm_request_sheet.dart';
import 'widgets/plate_lookup_sheet.dart';

class AssistMapScreen extends StatefulWidget {
  const AssistMapScreen({super.key});

  @override
  State<AssistMapScreen> createState() => _AssistMapScreenState();
}

class _AssistMapScreenState extends State<AssistMapScreen> {
  final _session = AssistSession();
  final _mapController = MapController();
  LatLng _position = const LatLng(47.9184, 106.9177);
  bool _busy = false;
  Timer? _nearbyTimer;
  bool _reviewOpen = false;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSession);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final loc = await LocationService.getCurrentPosition();
      _position = LatLng(loc.latitude, loc.longitude);
    } catch (_) {}
    await _session.bootstrap();
    if (!mounted) return;
    setState(() {});
    _nearbyTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      _session.fetchNearbyServiceMen(
        lat: _position.latitude,
        lng: _position.longitude,
      );
    });
    _session.fetchNearbyServiceMen(
      lat: _position.latitude,
      lng: _position.longitude,
    );
  }

  void _onSession() {
    if (!mounted) return;
    setState(() {});
    _maybePromptReview();
  }

  Future<void> _maybePromptReview() async {
    final call = _session.pendingReviewCall;
    if (call == null || _reviewOpen || !mounted) return;
    _reviewOpen = true;
    final result = await showCallReviewSheet(context: context, call: call);
    _reviewOpen = false;
    if (result == null) return;
    final id = (call['id'] as num?)?.toInt();
    if (id == null) return;
    await _session.submitReview(
      callId: id,
      rating: result['rating'] as int,
      review: result['review']?.toString(),
    );
  }

  bool get _hasActiveCall => _session.hasLiveCall;

  Future<bool> _ensureNearbyAvailable() async {
    await _session.fetchNearbyServiceMen(
      lat: _position.latitude,
      lng: _position.longitude,
    );
    if (!mounted) return false;
    if (_session.nearbyServiceMen.isNotEmpty) return true;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Ойрхон ажилтан алга',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            color: AppTheme.darkText,
          ),
        ),
        content: Text(
          'Одоогоор таны байршилд онлайн тусламжийн ажилтан олдсонгүй. '
          'Дараа дахин оролдоно уу.',
          style: GoogleFonts.nunito(
            color: AppTheme.mutedText,
            height: 1.4,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.neon),
            child: const Text('Ойлголоо'),
          ),
        ],
      ),
    );
    return false;
  }

  Future<void> _startCallFlow() async {
    if (_busy) return;
    final active = _session.activeCall;
    final status = active?['status']?.toString();
    if (_hasActiveCall) {
      _showActiveSheet();
      return;
    }
    if (active != null &&
        status == 'completed' &&
        active['driver_rating'] == null) {
      _session.promptReview(active);
      return;
    }
    if (_session.pendingReviewCall != null) {
      _maybePromptReview();
      return;
    }
    setState(() => _busy = true);
    try {
      final nearbyOk = await _ensureNearbyAvailable();
      if (!nearbyOk || !mounted) return;

      final plate = await showPlateLookupSheet(
        context: context,
        lookup: _session.lookupEquipmentByPlate,
      );
      if (plate == null || !mounted) return;

      if (_session.services.isEmpty) {
        await _session.bootstrap();
      }
      if (!mounted) return;
      final service = await showCatalogServiceSheet(context, _session.services);
      if (service == null || !mounted) return;

      final title = service['name_mn']?.toString() ??
          service['name']?.toString() ??
          'Тусламж';
      final confirm = await showConfirmRequestSheet(
        context: context,
        serviceTitle: title,
        location: _position,
      );
      if (confirm == null || !mounted) return;

      final serviceId = (service['id'] as num?)?.toInt();
      if (serviceId == null) return;

      await _session.createCall(
        serviceId: serviceId,
        lat: _position.latitude,
        lng: _position.longitude,
        equipmentId: plate.equipmentId,
        tenantId: plate.tenantId,
        plateNumber: plate.plate,
        note: confirm.note,
      );
      if (mounted) _showActiveSheet();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showActiveSheet() {
    final call = _session.activeCall;
    if (call == null) return;
    final st = call['status']?.toString() ?? '';
    final code = call['request_code']?.toString() ?? '';
    final man = call['assignedServiceMan'] as Map<String, dynamic>?;
    final canCancel = const {
      'searching',
      'ringing',
      'assigned',
      'en_route',
    }.contains(st);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Идэвхтэй дуудлага',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Код: $code', style: GoogleFonts.nunito(color: AppTheme.mutedText)),
                Text('Төлөв: $st', style: GoogleFonts.nunito(color: AppTheme.mutedText)),
                if (man != null)
                  Text(
                    'Туслагч: ${man['full_name'] ?? '—'}',
                    style: GoogleFonts.nunito(color: AppTheme.darkText),
                  ),
                if (call['eta_minutes'] != null)
                  Text(
                    'ETA: ${call['eta_minutes']} мин',
                    style: GoogleFonts.nunito(color: AppTheme.mutedText),
                  ),
                const SizedBox(height: 16),
                if (canCancel)
                  OutlinedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await _session.cancelActive();
                    },
                    child: const Text('Цуцлах'),
                  ),
                if (st == 'completed' && call['driver_rating'] == null)
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(context);
                    _session.promptReview(Map<String, dynamic>.from(call));
                    },
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.neon),
                    child: const Text('Үнэлгээ өгөх'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nearbyTimer?.cancel();
    _session.removeListener(_onSession);
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final helper = _session.serviceManLocation;
    final nearby = _session.nearbyServiceMen;

    final nearbyCount = nearby.length;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      appBar: AppBar(
        elevation: 0.5,
        scrolledUnderElevation: 1,
        backgroundColor: AppTheme.cardBg,
        foregroundColor: AppTheme.darkText,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Замын тусламж',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: AppTheme.darkText,
              ),
            ),
            Text(
              nearbyCount == 0
                  ? 'Ойрхон ажилтан алга'
                  : '$nearbyCount ажилтан ойрхон',
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: nearbyCount == 0
                    ? const Color(0xFFE65100)
                    : AppTheme.neon,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Байршил шинэчлэх',
            onPressed: () async {
              try {
                final loc = await LocationService.getCurrentPosition();
                if (!mounted) return;
                setState(() {
                  _position = LatLng(loc.latitude, loc.longitude);
                });
                _mapController.move(_position, _mapController.camera.zoom);
              } catch (_) {}
              await _session.fetchNearbyServiceMen(
                lat: _position.latitude,
                lng: _position.longitude,
              );
            },
            icon: const Icon(Icons.my_location_rounded),
          ),
          IconButton(
            tooltip: 'Шинэчлэх',
            onPressed: () async {
              await _session.bootstrap();
              await _session.fetchNearbyServiceMen(
                lat: _position.latitude,
                lng: _position.longitude,
              );
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _position,
              initialZoom: 14,
              onTap: (_, latLng) => setState(() => _position = latLng),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'mn.rcos.road',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _position,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.my_location,
                      color: AppTheme.neon,
                      size: 32,
                    ),
                  ),
                  if (helper != null)
                    Marker(
                      point: helper,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: Color(0xFFFF7043),
                        size: 30,
                      ),
                    ),
                  ...nearby.map((m) {
                    final lat = m['lat'] ?? m['last_lat'];
                    final lng = m['lng'] ?? m['last_lng'];
                    if (lat == null || lng == null) {
                      return Marker(
                        point: _position,
                        child: const SizedBox.shrink(),
                      );
                    }
                    return Marker(
                      point: LatLng(
                        (lat as num).toDouble(),
                        (lng as num).toDouble(),
                      ),
                      width: 28,
                      height: 28,
                      child: Icon(
                        Icons.person_pin_circle,
                        color: AppTheme.neon.withValues(alpha: 0.7),
                        size: 26,
                      ),
                    );
                  }),
                ],
              ),
              if (helper != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [_position, helper],
                      color: AppTheme.neon,
                      strokeWidth: 3,
                    ),
                  ],
                ),
            ],
          ),
          if (_session.loading)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x66000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          if (_session.error != null)
            Positioned(
              left: 16,
              right: 16,
              top: 12,
              child: Material(
                color: Colors.red.shade800,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _session.error!,
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              child: FilledButton(
                onPressed: _busy ? null : _startCallFlow,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F6B52),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _hasActiveCall ? 'Дуудлага харах' : 'Тусламж дуудах',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
