import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/inspection/screens/inspection_hub_screen.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/mobile_session_store.dart';
import 'package:skyradio/tab/member.dart';
import 'package:skyradio/tab/home.dart';
import 'package:skyradio/screen/fuel_hub.dart';
import 'package:skyradio/screen/fuel_permissions.dart';
import 'package:skyradio/screen/modules_hub.dart';
import 'package:skyradio/theme/theme_provider.dart';
import 'package:skyradio/widgets/hero_header.dart';

class _NavDest {
  const _NavDest({
    required this.icon,
    required this.label,
    required this.child,
    this.heroHeader = false,
  });

  final IconData icon;
  final String label;
  final Widget child;

  /// The tab draws a brand-colour hero under the status bar.
  final bool heroHeader;
}

/// Lets screens inside the tabs (Модуль) switch to the Хүлээлцэх tab instead
/// of opening a second InspectionHubScreen: two hubs would each keep their
/// own InspectionStore cache and could save over each other's drafts.
class HomeTabs extends InheritedWidget {
  const HomeTabs({super.key, required this.openHandover, required super.child});

  /// Switches to the Хүлээлцэх tab; with [startNew] it also starts the new
  /// handover flow there. Returns false when the user has no such tab.
  final bool Function({bool startNew}) openHandover;

  static HomeTabs? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeTabs>();

  @override
  bool updateShouldNotify(HomeTabs oldWidget) => false;
}

class Home extends StatefulWidget {
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;
  bool _navReady = false;
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  final GlobalKey<FuelHubScreenState> _fuelKey =
      GlobalKey<FuelHubScreenState>();
  final GlobalKey<InspectionHubScreenState> _handoverKey =
      GlobalKey<InspectionHubScreenState>();
  List<_NavDest> _destinations = const [];

  @override
  void initState() {
    super.initState();
    _loadNavPermissions();
  }

  Future<void> _loadNavPermissions() async {
    final canHandover = await ApiClient.hasAnyExactPermission([
      'equipment.handover',
    ]);
    final canFuel = await FuelPermissions.canAny();
    if (!mounted) return;

    // Shop moved into Модуль (same shop.sell / shop.buy check there).
    final destinations = <_NavDest>[
      _NavDest(
        icon: Icons.home_outlined,
        label: 'Нүүр',
        heroHeader: true,
        child: HomeScreen(key: _homeKey, username: ''),
      ),
      if (canHandover)
        _NavDest(
          icon: Icons.assignment_turned_in_outlined,
          label: 'Хүлээлцэх',
          heroHeader: true,
          child: InspectionHubScreen(key: _handoverKey),
        ),
      if (canFuel)
        _NavDest(
          icon: Icons.local_gas_station_outlined,
          label: 'Шатахуун',
          child: FuelHubScreen(key: _fuelKey),
        ),
      const _NavDest(
        icon: Icons.grid_view_outlined,
        label: 'Модуль',
        heroHeader: true,
        child: ModulesHubScreen(),
      ),
      const _NavDest(
        icon: Icons.person_outline,
        label: 'Профайл',
        heroHeader: true,
        child: Member(username: ''),
      ),
    ];

    setState(() {
      _destinations = destinations;
      _selectedIndex = 0;
      _navReady = true;
    });
  }

  bool _openHandover({bool startNew = false}) {
    final index = _destinations.indexWhere(
      (d) => d.child is InspectionHubScreen,
    );
    if (index < 0) return false;
    _onItemTapped(index);
    if (startNew) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handoverKey.currentState?.startNew();
      });
    }
    return true;
  }

  void _onItemTapped(int index) {
    final previous = _selectedIndex;
    setState(() => _selectedIndex = index);
    if (index == 0 && previous != 0) {
      mobileSessionStore.refreshProfile();
    }
    if (index != previous && _destinations[index].child is FuelHubScreen) {
      _fuelKey.currentState?.reloadVisibleTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final theme = Theme.of(context);

    if (!_navReady) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: HomeTabs(
        openHandover: _openHandover,
        child: IndexedStack(
          key: ValueKey(themeProvider.mode),
          index: _selectedIndex,
          children: [
            for (final d in _destinations)
              d.heroHeader
                  ? d.child
                  : AnnotatedRegion<SystemUiOverlayStyle>(
                    value: defaultOverlayStyle(),
                    child: d.child,
                  ),
          ],
        ),
      ),
      bottomNavigationBar: Material(
        color: AppTheme.navBg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppTheme.line)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 75),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _destinations.length; i++)
                      Expanded(child: _navItem(i, _destinations[i])),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, _NavDest dest) {
    final selected = _selectedIndex == index;
    final color = selected ? AppTheme.accent : AppTheme.muted;

    return Semantics(
      selected: selected,
      button: true,
      label: dest.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _onItemTapped(index),
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 59),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? AppTheme.navPill : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(dest.icon, color: color, size: 23),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  dest.label,
                  maxLines: 1,
                  style: GoogleFonts.onest(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
