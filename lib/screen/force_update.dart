import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../color/color.dart';
import '../services/mobile_app_config.dart';
import '../widgets/main_button.dart';

class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key, required this.config});

  final MobileAppConfig config;

  static Future<bool> blockIfRequired(BuildContext context) async {
    final next = await MobileAppConfigService.fetch();
    if (!context.mounted || !next.requiresUpdate) return false;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ForceUpdateScreen(config: next)),
    );
    return true;
  }

  Future<void> _openStore() async {
    final url = Platform.isIOS ? config.appStoreUrl : config.playStoreUrl;
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.screenBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 16),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppTheme.tint,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    Icons.system_update_alt_rounded,
                    size: 40,
                    color: AppTheme.accent,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Шинэ хувилбар гарсан',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.onest(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Аппыг үргэлжлүүлэн ашиглахын тулд дэлгүүрээс шинэчлэнэ үү.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 1.45,
                    color: AppTheme.muted,
                  ),
                ),
                if (config.installedVersion.isNotEmpty ||
                    config.effectiveNewVersion.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    [
                      if (config.installedVersion.isNotEmpty)
                        'Одоогийн хувилбар: ${config.installedVersion}',
                      if (config.effectiveNewVersion.isNotEmpty)
                        'Шинэ хувилбар: ${config.effectiveNewVersion}',
                    ].join('\n'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const Spacer(),
                MainButton(
                  label: Platform.isIOS
                      ? 'App Store-оос шинэчлэх'
                      : 'Play Store-оос шинэчлэх',
                  icon: Icons.system_update_alt_rounded,
                  onPressed: _openStore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
