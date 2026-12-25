import 'package:flutter/material.dart';

import '../color/color.dart';
import '../widgets/app_tab_bar.dart';
import '../widgets/empty_state.dart';
import '../widgets/screen_header.dart';
import 'fuel_disbursement.dart';
import 'fuel_intake.dart';
import 'fuel_permissions.dart';
import 'fuel_receive.dart';
import 'fuel_transfer.dart';

/// Tabs of [FuelHubScreen]. Positions depend on permissions, so callers name
/// the tab instead of passing an index.
enum FuelTab { issue, receive, transfer, intake }

/// Bottom-nav "Шатахуун" destination.
/// Tabs: mobile catalog keys, web fuel create grants, or нярав/admin role.
class FuelHubScreen extends StatefulWidget {
  const FuelHubScreen({super.key, this.initialTab, this.showBack = false});

  /// Tab to open first; ignored when the user cannot see it.
  final FuelTab? initialTab;

  /// Opened from Модуль: show a back button in the header.
  final bool showBack;

  @override
  State<FuelHubScreen> createState() => FuelHubScreenState();
}

class FuelHubScreenState extends State<FuelHubScreen> {
  /// One silent-reload signal per form tab.
  final _reload = {
    for (final t in FuelTab.values) t: ValueNotifier<int>(0),
  };
  List<FuelTab> _tabIds = const [];
  FuelTab? _shownTab;

  bool _loading = true;
  bool _canIssue = false;
  bool _canReceive = false;
  bool _canTransfer = false;
  bool _canIntake = false;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  @override
  void dispose() {
    for (final n in _reload.values) {
      n.dispose();
    }
    super.dispose();
  }

  void _bump(FuelTab tab) => _reload[tab]!.value++;

  /// Home calls this when the user comes back to Шатахуун from another
  /// bottom tab: the visible form refreshes its options silently.
  void reloadVisibleTab() {
    final tab = _shownTab;
    if (tab != null) _bump(tab);
  }

  void _onTabShown(int index) {
    if (index < 0 || index >= _tabIds.length) return;
    _shownTab = _tabIds[index];
    _bump(_shownTab!);
  }

  /// A save in any form changes stock and blocks: refresh all three.
  void _onSaved() {
    _bump(FuelTab.issue);
    _bump(FuelTab.transfer);
    _bump(FuelTab.intake);
  }

  Future<void> _loadPermissions() async {
    final issue = await FuelPermissions.canIssue();
    final receive = await FuelPermissions.canReceive();
    final transfer = await FuelPermissions.canTransfer();
    final intake = await FuelPermissions.canIntake();
    if (!mounted) return;
    setState(() {
      _canIssue = issue;
      _canReceive = receive;
      _canTransfer = transfer;
      _canIntake = intake;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    if (_loading) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'Шатахуун', showBack: widget.showBack),
              const Expanded(child: Center(child: CircularProgressIndicator())),
            ],
          ),
        ),
      );
    }

    final tabs = <Tab>[
      if (_canIssue) const Tab(text: 'Олголт'),
      if (_canReceive) const Tab(text: 'Хүлээн авах'),
      if (_canTransfer) const Tab(text: 'Түлш шилжилт'),
      if (_canIntake) const Tab(text: 'Түлш авалт'),
    ];
    final tabIds = <FuelTab>[
      if (_canIssue) FuelTab.issue,
      if (_canReceive) FuelTab.receive,
      if (_canTransfer) FuelTab.transfer,
      if (_canIntake) FuelTab.intake,
    ];
    final views = <Widget>[
      // Form tabs stay alive so typed text and photos survive a tab switch.
      // The QR scanner tab is not kept, so its camera stops when left.
      if (_canIssue)
        _KeepAlive(
          child: FuelDisbursementScreen(
            embedded: true,
            reload: _reload[FuelTab.issue],
            onSaved: _onSaved,
          ),
        ),
      if (_canReceive) const FuelReceiveScreen(embedded: true),
      if (_canTransfer)
        _KeepAlive(
          child: FuelTransferScreen(
            embedded: true,
            reload: _reload[FuelTab.transfer],
            onSaved: _onSaved,
          ),
        ),
      if (_canIntake)
        _KeepAlive(
          child: FuelIntakeScreen(
            embedded: true,
            reload: _reload[FuelTab.intake],
            onSaved: _onSaved,
          ),
        ),
    ];

    if (tabs.isEmpty) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'Шатахуун', showBack: widget.showBack),
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title:
                        'Түлшний эрх олгогдоогүй байна.\nАдмин Roles → Mobile permissions-оос тохируулна уу.',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final initialIndex =
        widget.initialTab == null ? -1 : tabIds.indexOf(widget.initialTab!);
    _tabIds = tabIds;
    _shownTab ??= tabIds[initialIndex < 0 ? 0 : initialIndex];

    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialIndex < 0 ? 0 : initialIndex,
      child: ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              ScreenHeader(title: 'Шатахуун', showBack: widget.showBack),
              _TabShownListener(onShown: _onTabShown),
              AppTabBar(tabs: tabs),
              Expanded(
                child: TabBarView(
                  physics: const NeverScrollableScrollPhysics(),
                  children: views,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reports the index each time a different tab of the enclosing
/// [DefaultTabController] is selected.
class _TabShownListener extends StatefulWidget {
  const _TabShownListener({required this.onShown});

  final ValueChanged<int> onShown;

  @override
  State<_TabShownListener> createState() => _TabShownListenerState();
}

class _TabShownListenerState extends State<_TabShownListener> {
  TabController? _controller;
  int _last = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = DefaultTabController.of(context);
    if (identical(c, _controller)) return;
    _controller?.removeListener(_changed);
    _controller = c..addListener(_changed);
    _last = c.index;
  }

  void _changed() {
    final i = _controller!.index;
    if (i == _last) return;
    _last = i;
    widget.onShown(i);
  }

  @override
  void dispose() {
    _controller?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Keeps a [TabBarView] page alive while another tab is shown.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    super.build(context);
    return widget.child;
  }
}
