import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's dark-mode preference across app restarts using
/// SharedPreferences (no Firestore round-trip needed for a UI setting).
class ThemeProvider extends ChangeNotifier {
  static const String _prefsKey = 'isDarkMode';

  ThemeMode themeMode = ThemeMode.system;

  ThemeProvider() {
    _loadFromPrefs();
  }

  bool get isDarkMode => themeMode == ThemeMode.dark;

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getBool(_prefsKey);
    if (stored == null) {
      themeMode = ThemeMode.system;
    } else {
      themeMode = stored ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool enabled) async {
    themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}
