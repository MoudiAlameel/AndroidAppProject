import 'package:flutter/material.dart';

import '../app_state.dart';
import '../routes.dart';
import '../services/tamam_backend.dart';
import '../widgets/list_sheets.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 7: Lists (the Lists tab of the bottom bar).
///
/// "All tasks" row, a grid of list cards with active counts, and the
/// New list button. Long-press a list to open List options.
class ListsScreen extends StatefulWidget {
  const ListsScreen({super.key});

  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  // fallback lists if nobody is signed in yet
  List<TaskList> _lists = const [
    TaskList(
      id: 'university',
      name: 'University',
      color: Color(0xFF3A68B8),
      icon: Icons.school_outlined,
      activeCount: 8,
      completedCount: 12,
    ),
    TaskList(
      id: 'personal',
      name: 'Personal',
      color: Color(0xFF1D7A64),
      icon: Icons.eco_outlined,
      activeCount: 4,
      completedCount: 6,
    ),
    TaskList(
      id: 'shopping',
      name: 'Shopping',
      color: Color(0xFFD9534F),
      icon: Icons.shopping_bag_outlined,
      activeCount: 2,
      completedCount: 5,
    ),
    TaskList(
      id: 'inbox',
      name: 'Inbox',
      color: Color(0xFF3A5A8C),
      icon: Icons.inbox_outlined,
      isDefault: true,
      activeCount: 3,
      completedCount: 1,
    ),
  ];

  bool get _hasSignedInUser => AppState.currentUserId.value != null;

  @override
  void initState() {
    super.initState();
    AppState.lists.addListener(_onDbListsChanged);
    if (_hasSignedInUser) {
      if (AppState.lists.value.isNotEmpty) {
        _lists = AppState.lists.value;
      }
      _loadFromDb();
    }
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_onDbListsChanged);
    super.dispose();
  }

  void _onDbListsChanged() {
    if (!mounted || !_hasSignedInUser) return;
    setState(() {
      _lists = AppState.lists.value;
    });
  }

  Future<void> _loadFromDb() async {
    final loaded = await ListService.loadLists();
    if (!mounted) return;
    setState(() {
      _lists = loaded;
    });
  }

  int get _totalActive => _lists.fold(0, (sum, list) => sum + list.activeCount);

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openList(TaskList list) async {
    await Navigator.of(context).pushNamed(Routes.listDetails, arguments: list);
    if (_hasSignedInUser) {
      await _loadFromDb();
    }
  }

  void _openAllTasks() {
    _openList(
      TaskList(
        id: 'all',
        name: 'All tasks',
        color: Theme.of(context).colorScheme.primary,
        activeCount: _totalActive,
        completedCount: _lists.fold(
          0,
          (sum, list) => sum + list.completedCount,
        ),
      ),
    );
  }

  Future<void> _createList() async {
    final draft = await showNewListSheet(
      context,
      takenNames: _lists.map((l) => l.name),
    );
    if (draft == null || !mounted) return;

    if (_hasSignedInUser) {
      final created = await ListService.createList(draft.name, draft.color);
      if (!mounted) return;
      if (created == null) {
        _showMessage('Could not create list "${draft.name}".');
        return;
      }
      _showMessage('List "${draft.name}" created');
      return;
    }

    final newList = TaskList(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: draft.name,
      color: draft.color,
    );
    setState(() {
      // Keep Inbox last, like the design.
      final inboxIndex = _lists.indexWhere((l) => l.isDefault);
      final updated = [..._lists];
      updated.insert(inboxIndex == -1 ? updated.length : inboxIndex, newList);
      _lists = updated;
    });
    _showMessage('List "${draft.name}" created');
  }

  Future<void> _showOptions(TaskList list) async {
    final option = await showListOptionsSheet(context, list);
    if (option == null || !mounted) return;

    switch (option) {
      case RenameListOption():
        await _renameList(list);
      case ChangeColorOption(:final color):
        if (list.dbId != null) {
          await ListService.changeListColor(list, color);
        } else {
          _replace(list.copyWith(color: color));
        }
      case DeleteListOption():
        await _deleteList(list);
    }
  }

  Future<void> _renameList(TaskList list) async {
    final draft = await showNewListSheet(
      context,
      takenNames: _lists.map((l) => l.name),
      existing: list,
    );
    if (draft == null || !mounted) return;

    if (list.dbId != null) {
      final ok = await ListService.updateList(
        list,
        newName: draft.name,
        newColor: draft.color,
      );
      if (!ok && mounted) {
        _showMessage('Could not update list.');
      }
      return;
    }
    _replace(list.copyWith(name: draft.name, color: draft.color));
  }

  Future<void> _deleteList(TaskList list) async {
    if (list.isDefault) return; // Inbox cannot be deleted.

    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete "${list.name}"?',
      message: list.activeCount + list.completedCount == 0
          ? 'This list is empty.'
          : 'Its ${list.activeCount + list.completedCount} tasks will move '
                'to Inbox, so no task is lost.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    if (list.dbId != null) {
      final ok = await ListService.deleteList(list);
      if (!mounted) return;
      if (ok) {
        _showMessage('List deleted. Its tasks moved to Inbox.');
      } else {
        _showMessage('Could not delete list.');
      }
      return;
    }

    setState(() {
      _lists = [
        for (final l in _lists)
          if (l.id != list.id)
            l.isDefault
                ? l.copyWith(
                    activeCount: l.activeCount + list.activeCount,
                    completedCount: l.completedCount + list.completedCount,
                  )
                : l,
      ];
    });
    _showMessage('List deleted. Its tasks moved to Inbox.');
  }

  void _replace(TaskList updated) {
    setState(() {
      _lists = [for (final l in _lists) l.id == updated.id ? updated : l];
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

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
                  onPressed: () async {
                    await Navigator.of(context).pushNamed(Routes.search);
                    if (_hasSignedInUser) await _loadFromDb();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Your lists', style: textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(
              'Keep every part of life organized.',
              style: textTheme.bodyMedium?.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 20),
            _AllTasksRow(activeCount: _totalActive, onTap: _openAllTasks),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _lists.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.95,
              ),
              itemBuilder: (context, i) => _ListCard(
                list: _lists[i],
                onTap: () => _openList(_lists[i]),
                onLongPress: () => _showOptions(_lists[i]),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: cs.primary,
                side: BorderSide(color: cs.primary),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: _createList,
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
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'All tasks',
                  style: textTheme.titleMedium?.copyWith(fontSize: 20),
                ),
              ),
              Text(
                '$activeCount active',
                style: textTheme.bodyMedium?.copyWith(fontSize: 17),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.list,
    required this.onTap,
    required this.onLongPress,
  });

  final TaskList list;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: list.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(list.icon, color: list.color, size: 28),
              ),
              const Spacer(),
              Text(
                list.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge,
              ),
              Text(
                '${list.activeCount} active',
                style: textTheme.bodyMedium?.copyWith(fontSize: 17),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
