import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/features/gps_live/gps_live.dart';
import 'package:skyradio/features/operations/operations.dart';
import 'package:skyradio/home/home.dart';
import 'package:skyradio/screen/fuel_hub.dart';
import 'package:skyradio/screen/fuel_permissions.dart';
import 'package:skyradio/screen/shop_hub.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/widgets/hero_header.dart';
import 'package:skyradio/widgets/notification_bell_button.dart';

/// Bottom-nav Модуль: one page with a section per module. Each button opens
/// its target directly inside the nested navigator, so the bottom nav stays.
class ModulesHubScreen extends StatefulWidget {
  const ModulesHubScreen({super.key});

  @override
  State<ModulesHubScreen> createState() => _ModulesHubScreenState();
}

class _ModulesHubScreenState extends State<ModulesHubScreen> {
  final _navKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _navKey.currentState;
        if (nav != null && nav.canPop()) nav.pop();
      },
      child: Navigator(
        key: _navKey,
        onGenerateRoute: (settings) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _ModulesPage(),
          );
        },
      ),
    );
  }
}

class _ModuleButton {
  const _ModuleButton(this.label, WidgetBuilder this.builder) : onTap = null;

  /// A button that does something other than push a screen.
  const _ModuleButton.action(this.label, VoidCallback this.onTap)
    : builder = null;

  final String label;
  final WidgetBuilder? builder;
  final VoidCallback? onTap;
}

class _ModuleSection {
  const _ModuleSection(this.icon, this.title, this.buttons);

  final IconData icon;
  final String title;
  final List<_ModuleButton> buttons;
}

class _ModulesPage extends StatefulWidget {
  const _ModulesPage();

  @override
  State<_ModulesPage> createState() => _ModulesPageState();
}

class _ModulesPageState extends State<_ModulesPage> {
  bool _loading = true;

  // Each flag is the check its target screen (or the old entry) already uses.
  bool _canHandover = false;
  bool _canFuelIssue = false;
  bool _canFuelReceive = false;
  bool _canFuelTransfer = false;
  bool _canFuelIntake = false;
  bool _canShop = false;
  bool _canShopSell = false;
  bool _canShopBuy = false;
  bool _canGps = false;
  bool _canProject = false;
  bool _canBoard = false;
  bool _canCalendar = false;
  bool _canCompany = false;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<bool> _anyPermission(List<String> keys) async {
    for (final key in keys) {
      if (await ApiClient.hasPermission(key)) return true;
    }
    return false;
  }

  Future<void> _loadPermissions() async {
    // Same check as the Хүлээлцэх bottom-nav tab; these buttons switch to
    // that tab rather than open a second hub.
    final canHandover = await ApiClient.hasAnyExactPermission([
      'equipment.handover',
    ]);
    // Same checks as FuelHubScreen's tabs.
    final fuelIssue = await FuelPermissions.canIssue();
    final fuelReceive = await FuelPermissions.canReceive();
    final fuelTransfer = await FuelPermissions.canTransfer();
    final fuelIntake = await FuelPermissions.canIntake();
    // Same check as the removed shop tab; the buttons then follow
    // ShopHubScreen's own tab checks.
    final canShop = await ApiClient.hasAnyExactPermission([
      'shop.sell',
      'shop.buy',
    ]);
    final shopSell = await _anyPermission(['shop.sell', 'shop:*', 'shop:module']);
    final shopBuy = await _anyPermission(['shop.buy', 'shop:*', 'shop:module']);
    final canGps = await ApiClient.hasExactPermission('gps.live');
    final canProject = await OperationsPermissions.canProject();
    final canBoard = await OperationsPermissions.canBoard();
    final canCalendar = await OperationsPermissions.canCalendar();
    final canCompany = await OperationsPermissions.canCompany();
    if (!mounted) return;
    setState(() {
      _canHandover = canHandover;
      _canFuelIssue = fuelIssue;
      _canFuelReceive = fuelReceive;
      _canFuelTransfer = fuelTransfer;
      _canFuelIntake = fuelIntake;
      _canShop = canShop;
      _canShopSell = shopSell;
      _canShopBuy = shopBuy;
      _canGps = canGps;
      _canProject = canProject;
      _canBoard = canBoard;
      _canCalendar = canCalendar;
      _canCompany = canCompany;
      _loading = false;
    });
  }

  List<_ModuleSection> _sections() {
    final sections = <_ModuleSection>[
      _ModuleSection(
        Icons.assignment_turned_in_outlined,
        'Хүлээлцэх / шалгалт',
        [
          if (_canHandover) ...[
            _ModuleButton.action(
              'Шинэ хүлээлцэх',
              () => HomeTabs.maybeOf(context)?.openHandover(startNew: true),
            ),
            _ModuleButton.action(
              'Түүх',
              () => HomeTabs.maybeOf(context)?.openHandover(),
            ),
          ],
        ],
      ),
      _ModuleSection(Icons.local_gas_station_outlined, 'Шатахуун', [
        if (_canFuelIssue)
          _ModuleButton(
            'Олголт',
            (_) => const FuelHubScreen(
              initialTab: FuelTab.issue,
              showBack: true,
            ),
          ),
        if (_canFuelReceive)
          _ModuleButton(
            'Хүлээн авах',
            (_) => const FuelHubScreen(
              initialTab: FuelTab.receive,
              showBack: true,
            ),
          ),
        if (_canFuelTransfer)
          _ModuleButton(
            'Түлш шилжилт',
            (_) => const FuelHubScreen(
              initialTab: FuelTab.transfer,
              showBack: true,
            ),
          ),
        if (_canFuelIntake)
          _ModuleButton(
            'Түлш авалт',
            (_) => const FuelHubScreen(
              initialTab: FuelTab.intake,
              showBack: true,
            ),
          ),
      ]),
      _ModuleSection(Icons.storefront_outlined, 'Дэлгүүр', [
        if (_canShop && _canShopSell)
          _ModuleButton(
            'Худалдагч',
            (_) => const ShopHubScreen(
              initialTab: ShopTab.seller,
              showBack: true,
            ),
          ),
        if (_canShop && _canShopBuy)
          _ModuleButton(
            'Худалдан авагч',
            (_) => const ShopHubScreen(
              initialTab: ShopTab.buyer,
              showBack: true,
            ),
          ),
        if (_canShop)
          _ModuleButton(
            'Түүх',
            (_) => const ShopHubScreen(
              initialTab: ShopTab.history,
              showBack: true,
            ),
          ),
      ]),
      _ModuleSection(Icons.location_on_outlined, 'GPS', [
        if (_canGps)
          _ModuleButton(
            'Байршил',
            (_) => const GpsLiveScreen(showBack: true),
          ),
      ]),
      _ModuleSection(Icons.work_outline_rounded, 'Төсөл / Ажил', [
        if (_canProject)
          _ModuleButton('Төсөл', (_) => const ProjectListScreen()),
        if (_canBoard)
          _ModuleButton('Самбар', (_) => const ProjectBoardScreen()),
        if (_canCalendar)
          _ModuleButton('Календар', (_) => const ProjectCalendarScreen()),
        if (_canCompany)
          _ModuleButton('Компаниуд', (_) => const CompanyListScreen()),
      ]),
    ];
    return sections.where((s) => s.buttons.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: heroOverlayStyle(),
      child: ColoredBox(
        color: AppTheme.screenBg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroHeader(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Модуль',
                      style: GoogleFonts.onest(
                        fontSize: 28,
                        height: 48 / 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppTheme.heroInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const NotificationBellButton(onHero: true),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final sections = _sections();
    if (sections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Хандах эрхтэй модуль байхгүй байна.',
            textAlign: TextAlign.center,
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      itemCount: sections.length,
      itemBuilder:
          (context, i) =>
              _buildSection(sections[i], last: i == sections.length - 1),
    );
  }

  Widget _buildSection(_ModuleSection section, {required bool last}) {
    final n = section.buttons.length;
    final columns = n == 1 ? 1 : (n == 3 ? 3 : 2);
    final rows = <List<_ModuleButton>>[
      for (var i = 0; i < n; i += columns)
        section.buttons.sublist(i, (i + columns).clamp(0, n)),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 16),
      decoration: BoxDecoration(
        border:
            last
                ? null
                : Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(section.icon, color: AppTheme.accent, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    section.title,
                    style: GoogleFonts.onest(
                      fontSize: 17,
                      height: 24 / 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var r = 0; r < rows.length; r++) ...[
            if (r > 0) const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: 8),
                    Expanded(
                      child:
                          c < rows[r].length
                              ? _buildButton(rows[r][c])
                              : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildButton(_ModuleButton button) {
    return Material(
      color: AppTheme.tint,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          final builder = button.builder;
          if (builder == null) {
            button.onTap?.call();
            return;
          }
          Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Center(
              child: Text(
                button.label,
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 15,
                  height: 18 / 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.accent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
