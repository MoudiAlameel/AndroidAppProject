import 'package:flutter/material.dart';

import '../app_state.dart';
import '../routes.dart';
import '../services/tamam_backend.dart';
import '../widgets/list_sheets.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_nav.dart';
import '../widgets/tamam_widgets.dart';

/// Screen 11: Empty list state.
///
/// [EmptyListState] is the reusable part (illustration, text and
/// "Add task" button). The List details screen (screen 10) can show it when
/// a tab has no tasks:
///
///   tasks.isEmpty ? EmptyListState(onAddTask: ...) : ListView(...)
///
/// [EmptyListScreen] is a full screen around it (header, tabs, bottom bar)
/// that the app opens for a list with no tasks until List details is ready.
class EmptyListState extends StatelessWidget {
  const EmptyListState({
    super.key,
    this.title = 'Nothing here yet',
    this.message = 'Add your first task to this list.',
    this.onAddTask,
  });

  final String title;
  final String message;

  /// Hide the button by passing null (for example on the Completed tab).
  final VoidCallback? onAddTask;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _EmptyIllustration(
              color: cs.primary,
              background: cs.primaryContainer,
            ),
            const SizedBox(height: 28),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(fontSize: 28),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(fontSize: 17),
            ),
            if (onAddTask != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: ElevatedButton.icon(
                  onPressed: onAddTask,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add task'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Mint circle with a blank note card, drawn with widgets.
class _EmptyIllustration extends StatelessWidget {
  const _EmptyIllustration({required this.color, required this.background});

  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    Widget line(double width) => Container(
      width: width,
      height: 8,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(4),
      ),
    );

    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Container(
        width: 100,
        height: 120,
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(64),
            const SizedBox(height: 12),
            line(44),
            const SizedBox(height: 12),
            line(56),
          ],
        ),
      ),
    );
  }
}

enum _TaskFilter { all, active, completed }

/// A list screen that shows [EmptyListState]. Opened with
///   Navigator.pushNamed(context, Routes.listDetails, arguments: taskList);
class EmptyListScreen extends StatefulWidget {
  const EmptyListScreen({super.key, required this.list});

  final TaskList list;

  @override
  State<EmptyListScreen> createState() => _EmptyListScreenState();
}

class _EmptyListScreenState extends State<EmptyListScreen> {
  _TaskFilter _filter = _TaskFilter.active;
  late TaskList _list = widget.list;

  void _addTask() {
    Navigator.of(context).pushNamed(Routes.addTask, arguments: _list);
  }

  Future<void> _openOptions() async {
    final option = await showListOptionsSheet(context, _list);
    if (option == null || !mounted) return;

    switch (option) {
      case RenameListOption():
        final draft = await showNewListSheet(
          context,
          takenNames: AppState.lists.value.map((l) => l.name),
          existing: _list,
        );
        if (draft == null || !mounted) return;
        if (_list.dbId != null) {
          final ok = await ListService.updateList(
            _list,
            newName: draft.name,
            newColor: draft.color,
          );
          if (!ok || !mounted) return;
        }
        setState(() {
          _list = _list.copyWith(name: draft.name, color: draft.color);
        });
      case ChangeColorOption(:final color):
        if (_list.dbId != null) {
          await ListService.changeListColor(_list, color);
        }
        if (mounted) {
          setState(() {
            _list = _list.copyWith(color: color);
          });
        }
      case DeleteListOption():
        if (_list.isDefault) return;
        final confirmed = await showTamamConfirmDialog(
          context,
          icon: Icons.delete_outline_rounded,
          title: 'Delete "${_list.name}"?',
          message: _list.activeCount + _list.completedCount == 0
              ? 'This list is empty.'
              : 'Its ${_list.activeCount + _list.completedCount} tasks will move '
                    'to Inbox, so no task is lost.',
          confirmLabel: 'Delete',
        );
        if (!confirmed || !mounted) return;
        if (_list.dbId != null) {
          await ListService.deleteList(_list);
        }
        if (mounted) {
          Navigator.of(context).pop();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final list = _list;
    final isAllTasks = list.id == 'all';

    final (
      String title,
      String message,
      VoidCallback? onAdd,
    ) = switch (_filter) {
      _TaskFilter.completed => (
        'No completed tasks yet',
        'Tasks you finish will show here.',
        null,
      ),
      _ => ('Nothing here yet', 'Add your first task to this list.', _addTask),
    };

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: const TamamLogo(size: 36),
        actions: [
          if (!isAllTasks)
            IconButton(
              tooltip: 'List options',
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: _openOptions,
            ),
        ],
      ),
      bottomNavigationBar: const TamamBottomNav(
        selectedIndex: TamamBottomNav.lists,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  list.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${list.activeCount} active · '
                  '${list.completedCount} completed',
                  style: textTheme.bodyMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_TaskFilter>(
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? cs.primary
                            : cs.surface,
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? Colors.white
                            : cs.onSurface,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(value: _TaskFilter.all, label: Text('All')),
                      ButtonSegment(
                        value: _TaskFilter.active,
                        label: Text('Active'),
                      ),
                      ButtonSegment(
                        value: _TaskFilter.completed,
                        label: Text('Completed'),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (s) =>
                        setState(() => _filter = s.first),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: EmptyListState(
              title: title,
              message: message,
              onAddTask: onAdd,
            ),
          ),
        ],
      ),
    );
  }
}
