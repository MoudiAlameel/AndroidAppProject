import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small settings we keep in SharedPreferences (a key-value store) instead
/// of SQLite: who is signed in, the theme, and whether the welcome screen
/// has been finished.
///
///   final userId = await SessionManager.savedUserId();
class SessionManager {
  SessionManager._();

  static const String _keyUserId = 'signed_in_user_id';
  static const String _keyTheme = 'theme';
  static const String _keyWelcomeDone = 'welcome_done';
  static const String _keyWelcomeName = 'welcome_name';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  // -- signed in user --

  /// The id of the signed in user, or null if nobody is signed in.
  static Future<int?> savedUserId() async => (await _prefs).getInt(_keyUserId);

  static Future<void> saveUserId(int userId) async {
    await (await _prefs).setInt(_keyUserId, userId);
  }

  /// Sign out = forget who is signed in. Their tasks stay in the database.
  static Future<void> clearUserId() async {
    await (await _prefs).remove(_keyUserId);
  }

  // -- theme --

  /// Saved as "light", "dark" or "system" (the name of the ThemeMode).
  static Future<ThemeMode> savedTheme() async {
    final name = (await _prefs).getString(_keyTheme);
    return ThemeMode.values.firstWhere((mode) => mode.name == name,
        orElse: () => ThemeMode.system);
  }

  static Future<void> saveTheme(ThemeMode mode) async {
    await (await _prefs).setString(_keyTheme, mode.name);
  }

  // -- welcome screen --

  /// True once the welcome screen has been finished on this phone.
  static Future<bool> welcomeDone() async =>
      (await _prefs).getBool(_keyWelcomeDone) ?? false;

  /// The optional "What should we call you?" name, used as the display name
  /// when the account is created.
  static Future<String?> welcomeName() async =>
      (await _prefs).getString(_keyWelcomeName);

  static Future<void> finishWelcome(String name) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyWelcomeDone, true);
    if (name.trim().isEmpty) {
      await prefs.remove(_keyWelcomeName);
    } else {
      await prefs.setString(_keyWelcomeName, name.trim());
    }
  }
}
