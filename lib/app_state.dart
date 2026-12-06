import 'package:flutter/material.dart';

import 'models/user.dart';

/// global app state that the screens share.
///
/// we might switch to Provider later. everything here is just a ValueNotifier
/// so it should be easy to wrap in a ChangeNotifierProvider if we do
class AppState {
  AppState._();

  /// light / dark / system from the settings screen.
  /// main.dart listens to this and rebuilds MaterialApp when it changes
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.system,
  );

  /// which bottom nav tab is open (0 = today, 1 = lists, 2 = insights,
  /// 3 = settings). screens pushed on top (account, a list) set this and
  /// then pop back to the shell
  static final ValueNotifier<int> homeTab = ValueNotifier(0);

  static final ValueNotifier<int?> currentUserId = ValueNotifier(null);
  static final ValueNotifier<User?> dbUser = ValueNotifier(null);

  /// the logged in user (shown on settings + account)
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

/// the person using the app
class AppUser {
  const AppUser({required this.name, required this.email, this.displayName});

  final String name;
  final String email;
  final String? displayName;

  /// first letter of the name for the avatar circle
  String get initial {
    final trimmed = firstName.trim();
    if (trimmed.isNotEmpty) {
      return trimmed.characters.first.toUpperCase();
    }
    final fallback = name.trim();
    return fallback.isEmpty ? '?' : fallback.characters.first.toUpperCase();
  }

  /// display name if they set one, otherwise just the first word of the
  /// full name ("Ruby Ahmed" -> "Ruby")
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

/// a task list (University, Personal, Inbox, etc).
///
/// matches the lists table from our report: id, name, color, is_default.
/// the counts come from the tasks table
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

  /// only true for Inbox. you can't rename or delete the default list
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
