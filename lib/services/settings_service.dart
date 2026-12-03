import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/database_helper.dart';
import '../database/session_manager.dart';
import 'list_service.dart';

class SettingsService {
  SettingsService._();

  static Future<void> loadTheme() async {
    try {
      final session = await SessionManager.create();
      AppState.themeMode.value = _themeFromString(session.theme);
    } catch (_) {}
  }

  static Future<void> saveTheme(ThemeMode mode) async {
    AppState.themeMode.value = mode;
    try {
      final session = await SessionManager.create();
      await session.setTheme(_themeToString(mode));
    } catch (_) {}
  }

  // wipes user tasks/lists and puts the 4 starter lists back
  static Future<void> resetUserData() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return;

    await DatabaseHelper.instance.resetUserData(userId);
    await ListService.loadLists();
  }

  static ThemeMode _themeFromString(String value) {
    if (value == SessionManager.themeLight) return ThemeMode.light;
    if (value == SessionManager.themeDark) return ThemeMode.dark;
    return ThemeMode.system;
  }

  static String _themeToString(ThemeMode mode) {
    if (mode == ThemeMode.light) return SessionManager.themeLight;
    if (mode == ThemeMode.dark) return SessionManager.themeDark;
    return SessionManager.themeSystem;
  }
}
