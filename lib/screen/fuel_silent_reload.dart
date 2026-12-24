import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../services/fuel_service.dart';

/// Silent refresh of the fuel form options (tanks, equipment, people,
/// projects) for the kept-alive Шатахуун tabs.
///
/// - No spinner: the form stays on screen with its typed text and photo.
/// - A failed refresh keeps the old lists and shows nothing.
/// - Never applied during a submit; a request made then runs right after.
/// - Every load takes a ticket, so an older reply never overwrites a newer one.
mixin FuelSilentReload<T extends StatefulWidget> on State<T> {
  int _loadTicket = 0;
  bool _reloadPending = false;
  ValueListenable<int>? _reloadSignal;

  /// The first load is done and no error view is shown.
  bool get optionsReady;

  /// A submit is running.
  bool get submitInProgress;

  /// Stores [opts] and drops selections that are no longer listed.
  /// Called inside `setState`.
  void applyOptions(Map<String, List<Map<String, dynamic>>> opts);

  /// Starts a load; pass the result to [isLatestLoad] when it replies.
  int beginLoad() => ++_loadTicket;

  bool isLatestLoad(int ticket) => ticket == _loadTicket;

  /// Reloads silently whenever [signal] changes. Call from `initState`
  /// and `didUpdateWidget`; pass null from `dispose`.
  void listenForReload(ValueListenable<int>? signal) {
    if (identical(signal, _reloadSignal)) return;
    _reloadSignal?.removeListener(requestSilentReload);
    _reloadSignal = signal;
    _reloadSignal?.addListener(requestSilentReload);
  }

  void requestSilentReload() {
    if (!mounted) return;
    if (submitInProgress) {
      _reloadPending = true;
      return;
    }
    if (!optionsReady) return;
    _reloadPending = false;
    _silentReload();
  }

  Future<void> _silentReload() async {
    final ticket = beginLoad();
    final Map<String, List<Map<String, dynamic>>> opts;
    try {
      opts = await FuelService.loadOptions();
    } catch (_) {
      return;
    }
    if (!mounted || !isLatestLoad(ticket)) return;
    if (submitInProgress) {
      _reloadPending = true;
      return;
    }
    if (!optionsReady) return;
    setState(() => applyOptions(opts));
  }

  /// Call when a submit ends, after `_submitting` is false again.
  /// [onSaved] (from the tab host) refreshes every fuel tab; without a host
  /// only this screen is refreshed.
  void submitEnded({required bool saved, VoidCallback? onSaved}) {
    if (!mounted) return;
    if (saved) {
      _reloadPending = false;
      if (onSaved != null) {
        onSaved();
      } else {
        requestSilentReload();
      }
      return;
    }
    if (_reloadPending) requestSilentReload();
  }
}
