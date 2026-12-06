import 'package:flutter/material.dart';

import 'models/task_list.dart';
import 'models/user.dart';

/// App-wide state that several screens share.
///
/// Each field is a [ValueNotifier]: when its `.value` changes, every
/// `ValueListenableBuilder` (or listener) watching it rebuilds. That keeps the
/// screens in sync without a state-management package.
class AppState {
  AppState._();

  /// Light / dark / system, from the Settings screen. main.dart rebuilds
  /// MaterialApp when it changes.
  static final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier(ThemeMode.system);

  /// Which bottom bar tab is open: 0 Today, 1 Lists, 2 Insights, 3 Settings.
  static final ValueNotifier<int> homeTab = ValueNotifier(0);

  /// The signed in user, or null when nobody is signed in.
  static final ValueNotifier<User?> currentUser = ValueNotifier(null);

  /// The signed in user's lists with their task counts. Services reload this
  /// after every change, so screens that listen to it stay up to date.
  static final ValueNotifier<List<TaskList>> lists = ValueNotifier(const []);

  /// Shortcut for the signed in user's id (null when signed out).
  static int? get userId => currentUser.value?.id;

  /// Forget the signed in user (used when signing out).
  static void clear() {
    currentUser.value = null;
    lists.value = const [];
    homeTab.value = 0;
  }
}
