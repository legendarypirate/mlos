import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/inspection_models.dart';

class InspectionStore {
  static const _key = 'vehicle_inspections_v1';
  Future<SharedPreferences>? _prefsFuture;
  List<InspectionSession>? _cache;
  InspectionSession? _pendingSession;
  Timer? _saveTimer;

  Future<SharedPreferences> _prefs() =>
      _prefsFuture ??= SharedPreferences.getInstance();

  Future<List<InspectionSession>> loadAll() async {
    if (_cache != null) {
      return List<InspectionSession>.from(_cache!);
    }

    final prefs = await _prefs();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final sessions = list
          .map((e) => InspectionSession.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      _cache = sessions;
      return List<InspectionSession>.from(sessions);
    } catch (_) {
      return [];
    }
  }

  Future<void> save(InspectionSession session) async {
    final all = await loadAll();
    final idx = all.indexWhere((s) => s.id == session.id);
    if (idx >= 0) {
      all[idx] = session;
    } else {
      all.insert(0, session);
    }
    await _persist(all);
  }

  void saveDebounced(
    InspectionSession session, {
    Duration delay = const Duration(milliseconds: 350),
  }) {
    _pendingSession = session;
    _saveTimer?.cancel();
    _saveTimer = Timer(delay, () {
      final pending = _pendingSession;
      _pendingSession = null;
      if (pending != null) {
        unawaited(save(pending));
      }
    });
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    final pending = _pendingSession;
    _pendingSession = null;
    if (pending != null) {
      await save(pending);
    }
  }

  Future<void> remove(String id) async {
    final all = await loadAll();
    all.removeWhere((s) => s.id == id);
    await _persist(all);
  }

  Future<void> _persist(List<InspectionSession> all) async {
    _cache = List<InspectionSession>.from(all)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final prefs = await _prefs();
    await prefs.setString(
      _key,
      jsonEncode(_cache!.map((e) => e.toJson()).toList()),
    );
  }

  void dispose() {
    _saveTimer?.cancel();
  }
}
