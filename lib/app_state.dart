import 'package:flutter/material.dart';

import 'models/user.dart';

/// Small app-wide state used by these screens.
///
/// The coding team can replace this with Provider later. Each notifier is a
/// plain ValueNotifier, so a ChangeNotifierProvider can wrap it directly.
class AppState {
  AppState._();

  /// Light / Dark / System, chosen on the Settings screen.
  /// main.dart listens to it and rebuilds MaterialApp.
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.system,
  );

  /// Which bottom-navigation tab is selected (0 Today, 1 Lists, 2 Insights,
  /// 3 Settings). Screens pushed on top of the shell (Account, a list) set
  /// it and pop back to the shell.
  static final ValueNotifier<int> homeTab = ValueNotifier(0);

  static final ValueNotifier<int?> currentUserId = ValueNotifier(null);
  static final ValueNotifier<User?> dbUser = ValueNotifier(null);

  /// The signed-in user shown on Settings and Account.
  static final ValueNotifier<AppUser> user = ValueNotifier(
    const AppUser(name: 'Ruby Ahmed', email: 'ruby@student.edu'),
  );

  static final ValueNotifier<List<TaskList>> lists = ValueNotifier(const []);

  static void setSignedInUser(User signedInUser) {
    currentUserId.value = signedInUser.id;
    dbUser.value = signedInUser;
    user.value = AppUser(
      name: signedInUser.fullName,
      email: signedInUser.email,
      displayName: signedInUser.displayName,
    );
  }

  static void clearUser() {
    currentUserId.value = null;
    dbUser.value = null;
    lists.value = const [];
    homeTab.value = 0;
  }
}

/// The person using the app.
class AppUser {
  const AppUser({required this.name, required this.email, this.displayName});

  final String name;
  final String email;
  final String? displayName;

  /// First letter of the name, for the round avatar.
  String get initial {
    final trimmed = firstName.trim();
    if (trimmed.isNotEmpty) {
      return trimmed.characters.first.toUpperCase();
    }
    final fallback = name.trim();
    return fallback.isEmpty ? '?' : fallback.characters.first.toUpperCase();
  }

  /// Display name if set, otherwise first word of the name ("Ruby" from "Ruby Ahmed").
  String get firstName {
    final custom = displayName?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    final trimmed = name.trim();
    return trimmed.isEmpty ? '' : trimmed.split(RegExp(r'\s+')).first;
  }

  AppUser copyWith({String? name, String? email, String? displayName}) =>
      AppUser(
        name: name ?? this.name,
        email: email ?? this.email,
        displayName: displayName ?? this.displayName,
      );
}

/// A task list (University, Personal, Inbox, ...).
///
/// Mirrors the `lists` table in the report: id, name, color, is_default.
/// The counts come from the `tasks` table.
class TaskList {
  const TaskList({
    required this.id,
    required this.name,
    required this.color,
    this.icon = Icons.format_list_bulleted_rounded,
    this.isDefault = false,
    this.activeCount = 0,
    this.completedCount = 0,
  });

  final String id;
  final String name;
  final Color color;
  final IconData icon;

  /// True only for Inbox. The default list cannot be renamed or deleted.
  final bool isDefault;
  final int activeCount;
  final int completedCount;

  int? get dbId => int.tryParse(id);

  TaskList copyWith({
    String? name,
    Color? color,
    int? activeCount,
    int? completedCount,
  }) {
    return TaskList(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon,
      isDefault: isDefault,
      activeCount: activeCount ?? this.activeCount,
      completedCount: completedCount ?? this.completedCount,
    );
  }
}
