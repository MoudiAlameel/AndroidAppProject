import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/tamam_nav.dart';
import 'insights_screen.dart';
import 'lists_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

/// The main screen after signing in: the bottom bar and its 4 tabs.
///
/// The selected tab lives in [AppState.homeTab], so other screens can switch
/// tabs too. IndexedStack keeps every tab alive, so switching tabs doesn't
/// lose your scroll position.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppState.homeTab,
      builder: (context, index, _) => Scaffold(
        body: IndexedStack(
          index: index,
          children: const [
            TodayScreen(),
            ListsScreen(),
            InsightsScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: TamamBottomNav(
          selectedIndex: index,
          onSelected: (i) => AppState.homeTab.value = i,
        ),
      ),
    );
  }
}
