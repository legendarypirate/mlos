import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'assist_api.dart';
import 'assist_socket.dart';

class AssistSession extends ChangeNotifier {
  AssistSession() {
    socket = AssistSocket();
  }

  late final AssistSocket socket;

  List<dynamic> services = [];
  Map<String, dynamic>? activeCall;
  Map<String, dynamic>? pendingReviewCall;
  LatLng? serviceManLocation;
  List<Map<String, dynamic>> nearbyServiceMen = [];
  String? driverToken;
  int? driverId;
  int? tenantId;
  bool loading = true;
  String? error;
  Timer? _callPoll;

  static const _liveStatuses = {
    'searching',
    'ringing',
    'assigned',
    'en_route',
    'in_progress',
  };

  bool get isSearching {
    final s = activeCall?['status']?.toString();
    return s == 'searching' || s == 'ringing';
  }

  bool get hasLiveCall {
    final s = activeCall?['status']?.toString();
    return s != null && _liveStatuses.contains(s);
  }

  Future<void> bootstrap() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      services = await AssistApi.fetchCatalogServices();
      final session = await AssistApi.fetchSession();
      driverToken = session['driver_token']?.toString();
      driverId = session['driver_id'] is num
          ? (session['driver_id'] as num).toInt()
          : int.tryParse('${session['driver_id']}');
      tenantId = session['tenant_id'] is num
          ? (session['tenant_id'] as num).toInt()
          : int.tryParse('${session['tenant_id']}');
      if (driverToken != null) {
        _connectSocket();
      }
      await restoreActiveCall();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      services = [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void _connectSocket() {
    if (driverToken == null) return;
    socket.connect(driverToken!, onMessage: (msg) {
      final type = msg['type'];
      if (type == 'call_update') {
        final raw = msg['call'];
        if (raw is Map) {
          applyCallUpdate(Map<String, dynamic>.from(raw));
        }
      } else if (type == 'location_update') {
        serviceManLocation = LatLng(
          (msg['lat'] as num).toDouble(),
          (msg['lng'] as num).toDouble(),
        );
        if (activeCall != null) {
          activeCall = {
            ...activeCall!,
            'distance_km': msg['distance_km'],
            'eta_minutes': msg['eta_minutes'],
            'service_man_lat': msg['lat'],
            'service_man_lng': msg['lng'],
          };
        }
        notifyListeners();
      }
    });
  }

  void applyCallUpdate(Map<String, dynamic> call) {
    final st = call['status']?.toString();
    activeCall = call;
    _syncHelperLocation(call);

    if (st == 'completed' && call['driver_rating'] == null) {
      pendingReviewCall = call;
    } else if (st == 'completed' && call['driver_rating'] != null) {
      pendingReviewCall = null;
      activeCall = null;
      serviceManLocation = null;
    } else if (st == 'cancelled' || st == 'failed') {
      serviceManLocation = null;
      pendingReviewCall = null;
    }

    if (hasLiveCall || pendingReviewCall != null) {
      _ensureCallPoll();
    } else {
      _stopCallPoll();
    }
    notifyListeners();
  }

  void _syncHelperLocation(Map<String, dynamic>? call) {
    final lat = call?['service_man_lat'];
    final lng = call?['service_man_lng'];
    if (lat is num && lng is num) {
      serviceManLocation = LatLng(lat.toDouble(), lng.toDouble());
    }
  }

  Future<void> restoreActiveCall() async {
    try {
      final history = await AssistApi.fetchHistory();
      for (final c in history) {
        final st = c['status']?.toString();
        if (st != null && _liveStatuses.contains(st)) {
          applyCallUpdate(c);
          await refreshActiveCall();
          return;
        }
        if (st == 'completed' && c['driver_rating'] == null) {
          applyCallUpdate(c);
          await refreshActiveCall();
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> refreshActiveCall() async {
    final id = activeCall?['id'] ?? pendingReviewCall?['id'];
    if (id == null) return;
    try {
      final call = await AssistApi.fetchCall((id as num).toInt());
      applyCallUpdate(call);
    } catch (_) {}
  }

  void _ensureCallPoll() {
    if (_callPoll != null) return;
    _callPoll = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(refreshActiveCall());
    });
  }

  void _stopCallPoll() {
    _callPoll?.cancel();
    _callPoll = null;
  }

  Future<Map<String, dynamic>> lookupEquipmentByPlate(String plate) {
    return AssistApi.lookupEquipmentByPlate(plate);
  }

  Future<Map<String, dynamic>> createCall({
    required int serviceId,
    required double lat,
    required double lng,
    required int equipmentId,
    required int tenantId,
    String? plateNumber,
    String? note,
  }) async {
    final call = await AssistApi.createCall(
      serviceId: serviceId,
      lat: lat,
      lng: lng,
      equipmentId: equipmentId,
      tenantId: tenantId,
      plateNumber: plateNumber,
      note: note,
    );
    applyCallUpdate(call);
    unawaited(refreshActiveCall());
    return activeCall!;
  }

  Future<void> cancelActive() async {
    final id = activeCall?['id'];
    if (id == null) return;
    final call = await AssistApi.cancelCall((id as num).toInt());
    applyCallUpdate(call);
  }

  Future<void> promptReview(Map<String, dynamic> call) async {
    if (call['driver_rating'] != null) return;
    pendingReviewCall = call;
    notifyListeners();
  }

  Future<void> submitReview({
    required int callId,
    required int rating,
    String? review,
  }) async {
    final call = await AssistApi.submitReview(
      callId: callId,
      rating: rating,
      review: review,
    );
    applyCallUpdate(call);
  }

  Future<void> fetchNearbyServiceMen({
    required double lat,
    required double lng,
    double radiusKm = 25,
    int? serviceId,
  }) async {
    try {
      nearbyServiceMen = await AssistApi.fetchNearby(
        lat: lat,
        lng: lng,
        radiusKm: radiusKm,
        serviceId: serviceId,
      );
      notifyListeners();
    } catch (_) {}
  }

  @override
  void dispose() {
    _stopCallPoll();
    socket.dispose();
    super.dispose();
  }
}
