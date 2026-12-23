import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../theme/theme_provider.dart';

/// Compact dark/light toggle for app bars and headers.
class ThemeModeAppBarSwitch extends StatelessWidget {
  const ThemeModeAppBarSwitch({super.key, this.showLabel = false});

  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        final isDark = themeProvider.isDarkLooking;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: InkWell(
            onTap: () => themeProvider.cycle(),
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                showLabel ? 10 : 8,
                4,
                showLabel ? 6 : 4,
                4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    themeProvider.icon,
                    size: 18,
                    color: AppTheme.neon,
                  ),
                  if (showLabel) ...[
                    const SizedBox(width: 6),
                    Text(
                      themeProvider.label,
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkText,
                      ),
                    ),
                  ],
                  Transform.scale(
                    scale: 0.82,
                    child: Switch(
                      value: isDark,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      activeThumbColor: AppTheme.neon,
                      activeTrackColor: AppTheme.neon.withValues(alpha: 0.35),
                      onChanged: (_) => themeProvider.cycle(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
