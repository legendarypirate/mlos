import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// Tab bar for 4+ tabs or long names: scrolls sideways, accent underline,
/// a 1px line under it. Use [SegmentedTabs] for 2-3 short tabs.
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({super.key, required this.tabs, this.controller});

  final List<Widget> tabs;
  final TabController? controller;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Material(
      color: AppTheme.screenBg,
      child: TabBar(
        controller: controller,
        tabs: tabs,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 12),
        labelColor: AppTheme.accent,
        unselectedLabelColor: AppTheme.muted,
        indicatorColor: AppTheme.accent,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppTheme.line,
        dividerHeight: 1,
        overlayColor: WidgetStatePropertyAll(
          AppTheme.accent.withValues(alpha: 0.08),
        ),
        labelStyle: GoogleFonts.onest(
          fontSize: 16,
          height: 22 / 16,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: GoogleFonts.onest(
          fontSize: 16,
          height: 22 / 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
