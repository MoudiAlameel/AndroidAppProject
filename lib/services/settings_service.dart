import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/database_helper.dart';
import '../database/session_manager.dart';
import 'list_service.dart';

/// Theme and "reset app data" from the Settings screen.
class SettingsService {
  SettingsService._();

  /// Reads the saved theme into [AppState.themeMode].
  static Future<void> loadTheme() async {
    try {
      AppState.themeMode.value = await SessionManager.savedTheme();
    } catch (_) {
      // keep the default (system) theme
    }
  }

  /// Switches the theme right away and saves it for next time.
  static Future<void> saveTheme(ThemeMode mode) async {
    AppState.themeMode.value = mode;
    try {
      await SessionManager.saveTheme(mode);
    } catch (_) {
      // the theme still changes for this run
    }
  }

  /// Deletes the user's lists and tasks and puts the 4 starter lists back.
  static Future<void> resetUserData() async {
    final userId = AppState.userId;
    if (userId == null) return;
    await DatabaseHelper.instance.resetUserData(userId);
    await ListService.loadLists();
  }
}
