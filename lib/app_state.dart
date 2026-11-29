import 'package:flutter/material.dart';

/// Small app-wide state used by these screens.
///
/// The coding team can replace this with Provider later. Each notifier is a
/// plain ValueNotifier, so a ChangeNotifierProvider can wrap it directly.
class AppState {
  AppState._();

  /// Light / Dark / System, chosen on the Settings screen.
  /// main.dart listens to it and rebuilds MaterialApp.
  // TODO(coding team): load the saved value at start-up and save it on change:
  //   prefs.setString('theme_mode', mode.name);
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.system,
  );

  /// Which bottom-navigation tab is selected (0 Today, 1 Lists, 2 Insights,
  /// 3 Settings). Screens pushed on top of the shell (Account, a list) set
  /// it and pop back to the shell.
  static final ValueNotifier<int> homeTab = ValueNotifier(0);

  /// The signed-in user shown on Settings and Account.
  // TODO(coding team): fill from FirebaseAuth.instance.currentUser
  //   (displayName, email) and listen to authStateChanges().
  static final ValueNotifier<AppUser> user = ValueNotifier(
    const AppUser(name: 'Ruby Ahmed', email: 'ruby@student.edu'),
  );
}

/// The person using the app.
class AppUser {
  const AppUser({required this.name, required this.email});

  final String name;
  final String email;

  /// First letter of the name, for the round avatar.
  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }

  /// First word of the name ("Ruby" from "Ruby Ahmed").
  String get firstName {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '' : trimmed.split(RegExp(r'\s+')).first;
  }

  AppUser copyWith({String? name, String? email}) =>
      AppUser(name: name ?? this.name, email: email ?? this.email);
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
