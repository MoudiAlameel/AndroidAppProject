import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/task_list.dart';
import '../routes.dart';
import '../services/list_service.dart';
import '../widgets/list_sheets.dart';
import '../widgets/tamam_widgets.dart';

/// Lists tab: an "All tasks" row, a grid of list cards with their active
/// counts, and a "New list" button. Long press a list for its options.
///
/// It shows [AppState.lists], which the services reload after every change,
/// so this screen doesn't need any state of its own.
class ListsScreen extends StatelessWidget {
  const ListsScreen({super.key});

  Future<void> _createList(BuildContext context) async {
    final draft = await showNewListSheet(context);
    if (draft == null) return;
    final ok = await ListService.createList(draft.name, draft.color);
    if (!context.mounted) return;
    showSnack(
        context,
        ok
            ? 'List "${draft.name}" created'
            : 'Could not create list "${draft.name}".');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return ValueListenableBuilder<List<TaskList>>(
      valueListenable: AppState.lists,
      builder: (context, lists, _) {
        final totalActive =
            lists.fold(0, (sum, list) => sum + list.activeCount);

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    const TamamLogo(size: 40),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Search',
                      icon: const Icon(Icons.search_rounded, size: 28),
                      onPressed: () =>
                          Navigator.of(context).pushNamed(Routes.search),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Your lists', style: textTheme.headlineLarge),
                const SizedBox(height: 6),
                Text('Keep every part of life organized.',
                    style: textTheme.bodyMedium?.copyWith(fontSize: 17)),
                const SizedBox(height: 20),
                _AllTasksRow(
                  activeCount: totalActive,
                  // no arguments = "All tasks"
                  onTap: () =>
                      Navigator.of(context).pushNamed(Routes.listDetails),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.95,
                  shrinkWrap: true, // let the outer ListView do the scrolling
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final list in lists)
                      _ListCard(
                        list: list,
                        onTap: () => Navigator.of(context)
                            .pushNamed(Routes.listDetails, arguments: list),
                        onLongPress: () => showListOptions(context, list),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cs.primary,
                    side: BorderSide(color: cs.primary),
                    textStyle: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => _createList(context),
                  icon: const Icon(Icons.add_rounded, size: 26),
                  label: const Text('New list'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Long-press a list to rename or change its color.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AllTasksRow extends StatelessWidget {
  const _AllTasksRow({required this.activeCount, required this.onTap});

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return TamamCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration:
                BoxDecoration(color: cs.primary, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
              child: Text('All tasks',
                  style: textTheme.titleMedium?.copyWith(fontSize: 20))),
          Text('$activeCount active',
              style: textTheme.bodyMedium?.copyWith(fontSize: 17)),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard(
      {required this.list, required this.onTap, required this.onLongPress});

  final TaskList list;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = list.displayColor;
    return TamamCard(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(list.displayIcon, color: color, size: 28),
          ),
          const Spacer(),
          Text(list.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge),
          Text('${list.activeCount} active',
              style: textTheme.bodyMedium?.copyWith(fontSize: 17)),
        ],
      ),
    );
  }
}
