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
  State<FuelHubScreen> createState() => _FuelHubScreenState();
}

class _FuelHubScreenState extends State<FuelHubScreen> {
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
        const _KeepAlive(child: FuelDisbursementScreen(embedded: true)),
      if (_canReceive) const FuelReceiveScreen(embedded: true),
      if (_canTransfer)
        const _KeepAlive(child: FuelTransferScreen(embedded: true)),
      if (_canIntake) const _KeepAlive(child: FuelIntakeScreen(embedded: true)),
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
    super.build(context);
    return widget.child;
  }
}
