import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../color/color.dart';
import '../services/mobile_app_config.dart';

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
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.screenBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppTheme.lightTeal,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: const Icon(
                    Icons.system_update_alt_rounded,
                    size: 40,
                    color: AppTheme.neon,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Шинэ хувилбар гарсан',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Аппыг үргэлжлүүлэн ашиглахын тулд дэлгүүрээс шинэчлэнэ үү.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    height: 1.45,
                    color: AppTheme.mutedText,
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
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkText,
                    ),
                  ),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _openStore,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.neon,
                      foregroundColor: AppTheme.onNeon,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      Platform.isIOS ? 'App Store-оос шинэчлэх' : 'Play Store-оос шинэчлэх',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
