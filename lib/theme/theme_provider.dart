import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart' as neo;

final ThemeProvider themeProvider = ThemeProvider();

class ThemeProvider extends ChangeNotifier {
  static const _key = 'theme_mode';

  /// Set once, on the first launch of the redesign build.
  static const _redesignAppliedKey = 'theme_redesign_applied';

  ThemeMode _mode = ThemeMode.system;
  bool _ready = false;

  ThemeMode get mode => _mode;
  bool get ready => _ready;

  bool get isDarkLooking {
    if (_mode == ThemeMode.dark) return true;
    if (_mode == ThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  String get label => isDarkLooking ? 'Харанхуй' : 'Гэрэл';

  IconData get icon =>
      isDarkLooking ? Icons.dark_mode_outlined : Icons.light_mode_outlined;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    switch (raw) {
      case 'light':
        _mode = ThemeMode.light;
      case 'dark':
        _mode = ThemeMode.dark;
      case 'system':
        _mode = ThemeMode.system;
      default:
        _mode = ThemeMode.system;
    }
    _ready = true;
    _applySystemChrome();
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    _applySystemChrome();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_key, value);
  }

  /// The old build saved 'dark' for everyone (it turned `system` into dark),
  /// so on the first launch of the redesign switch to light once. After that
  /// the user's own choice is always kept.
  Future<void> applyRedesignDefaultOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_redesignAppliedKey) ?? false) return;
    await setMode(ThemeMode.light);
    await prefs.setString(_key, 'light');
    await prefs.setBool(_redesignAppliedKey, true);
  }

  /// Toggle light ↔ dark (skips system so the switch is always visible).
  Future<void> cycle() async {
    await setMode(isDarkLooking ? ThemeMode.light : ThemeMode.dark);
  }

  void _applySystemChrome() {
    final dark = isDarkLooking;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: dark ? neo.AppTheme.darkCard : neo.AppTheme.lightCard,
        systemNavigationBarIconBrightness:
            dark ? Brightness.light : Brightness.dark,
      ),
    );
  }
}
