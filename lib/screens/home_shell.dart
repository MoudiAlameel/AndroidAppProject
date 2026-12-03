import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/tamam_nav.dart';
import 'insights_screen.dart';
import 'lists_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

/// The main screen after sign in: the bottom bar and its four tabs.
///
/// Today and Insights belong to other teammates. Pass their screens in
/// [today] and [insights]; until then a placeholder is shown.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, this.today, this.insights});

  final Widget? today;
  final Widget? insights;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppState.homeTab,
      builder: (context, index, _) => Scaffold(
        body: IndexedStack(
          index: index,
          children: [
            today ?? const TodayScreen(),
            const ListsScreen(),
            insights ?? const InsightsScreen(),
            const SettingsScreen(),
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

/// Simple stand-in for a screen another teammate is building.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          '$title screen goes here',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
