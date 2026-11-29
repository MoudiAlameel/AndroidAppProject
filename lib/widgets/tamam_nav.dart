import 'package:flutter/material.dart';

import '../app_state.dart';
import '../routes.dart';

/// The bottom bar: Today, Lists, Insights, Settings.
///
/// On the home shell, pass [onSelected] to switch tabs. On a screen pushed on
/// top of the shell (Account, a list), leave [onSelected] out: tapping a tab
/// selects it and returns to the shell.
class TamamBottomNav extends StatelessWidget {
  const TamamBottomNav({
    super.key,
    required this.selectedIndex,
    this.onSelected,
  });

  static const int today = 0;
  static const int lists = 1;
  static const int insights = 2;
  static const int settings = 3;

  final int selectedIndex;
  final ValueChanged<int>? onSelected;

  void _goToTab(BuildContext context, int index) {
    AppState.homeTab.value = index;
    Navigator.of(
      context,
    ).popUntil((route) => route.settings.name == Routes.home || route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).colorScheme.outlineVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected ?? (i) => _goToTab(context, i),
        height: 72,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.format_list_bulleted_rounded),
            label: 'Lists',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
