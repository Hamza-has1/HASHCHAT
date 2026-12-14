import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Synchronizes theme mode (Day / Night / System) & chat font scale
/// with fast local persistence and optional Supabase settings sync.
class ThemeController extends ChangeNotifier {
  static const _kThemeKey = 'hc_theme_mode';
  static const _kFontKey = 'hc_font_size';

  ThemeMode _themeMode = ThemeMode.system;
  String _fontSize = 'medium';

  ThemeMode get themeMode => _themeMode;
  String get fontSize => _fontSize;

  double get messageFontScale {
    switch (_fontSize) {
      case 'small':
        return 0.9;
      case 'large':
        return 1.18;
      default:
        return 1.0;
    }
  }

  Future<void> loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_kThemeKey);
      final savedFont = prefs.getString(_kFontKey);
      if (savedMode != null || savedFont != null) {
        applyFromServer(
          savedMode ?? serverModeName,
          fontSize: savedFont,
          persistLocally: false,
        );
      }
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeKey, serverModeName);
      await prefs.setString(_kFontKey, _fontSize);
    } catch (_) {}
  }

  void applyFromServer(
    String mode, {
    String? fontSize,
    bool persistLocally = true,
  }) {
    final nextMode = switch (mode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    var changed = false;
    if (nextMode != _themeMode) {
      _themeMode = nextMode;
      changed = true;
    }
    if (fontSize != null && fontSize != _fontSize) {
      _fontSize = fontSize;
      changed = true;
    }
    if (changed) {
      notifyListeners();
      if (persistLocally) _saveLocal();
    }
  }

  /// Toggles cleanly between Day (Light) and Night (Dark) based on current brightness.
  String toggleDayNight(Brightness currentBrightness) {
    final next = currentBrightness == Brightness.dark ? 'light' : 'dark';
    applyFromServer(next);
    return next;
  }

  String get serverModeName {
    return switch (_themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}
