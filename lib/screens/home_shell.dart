import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/tamam_nav.dart';
import 'insights_screen.dart';
import 'lists_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

/// main screen after signing in: bottom bar + its 4 tabs.
///
/// today and insights are being made by other teammates. pass their screens
/// in [today] and [insights], until then it shows a placeholder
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

/// placeholder for a screen someone else is still building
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
