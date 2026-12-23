import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../widgets/screen_header.dart';
import 'fuel_disbursement.dart';
import 'fuel_intake.dart';
import 'fuel_permissions.dart';
import 'fuel_receive.dart';
import 'fuel_transfer.dart';

/// Bottom-nav "Шатахуун" destination.
/// Tabs: mobile catalog keys, web fuel create grants, or нярав/admin role.
class FuelHubScreen extends StatefulWidget {
  const FuelHubScreen({super.key});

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
        child: const SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'ШАТАХУУН'),
              Expanded(child: Center(child: CircularProgressIndicator())),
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
    final views = <Widget>[
      if (_canIssue) const FuelDisbursementScreen(embedded: true),
      if (_canReceive) const FuelReceiveScreen(embedded: true),
      if (_canTransfer) const FuelTransferScreen(embedded: true),
      if (_canIntake) const FuelIntakeScreen(embedded: true),
    ];

    if (tabs.isEmpty) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'ШАТАХУУН'),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Түлшний эрх олгогдоогүй байна.\nАдмин Roles → Mobile permissions-оос тохируулна уу.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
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

    return DefaultTabController(
      length: tabs.length,
      child: ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const ScreenHeader(title: 'ШАТАХУУН'),
              Container(
                color: AppTheme.cardBg,
                child: TabBar(
                  isScrollable: tabs.length > 3,
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: AppTheme.neon,
                  unselectedLabelColor: AppTheme.mutedText,
                  indicatorColor: AppTheme.neon,
                  indicatorWeight: 2.5,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                  labelStyle: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelStyle: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: tabs,
                ),
              ),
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
