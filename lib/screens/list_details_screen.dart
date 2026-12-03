import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/database_helper.dart';
import '../models/task.dart';
import '../routes.dart';
import '../services/tamam_backend.dart';
import '../widgets/list_sheets.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_nav.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'empty_list_screen.dart';
import 'task_details_screen.dart';

enum _ListTabFilter { all, active, completed }

class ListDetailsScreen extends StatefulWidget {
  const ListDetailsScreen({super.key, required this.list});

  final TaskList list;

  @override
  State<ListDetailsScreen> createState() => _ListDetailsScreenState();
}

class _ListDetailsScreenState extends State<ListDetailsScreen> {
  late TaskList _list = widget.list;
  _ListTabFilter _filter = _ListTabFilter.active;
  int _sort = DatabaseHelper.sortDueDate;
  List<Task> _tasks = const [];
  bool _loading = true;

  bool get _isAllTasks => _list.id == 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  int get _statusCode {
    switch (_filter) {
      case _ListTabFilter.all:
        return DatabaseHelper.statusAll;
      case _ListTabFilter.active:
        return DatabaseHelper.statusActive;
      case _ListTabFilter.completed:
        return DatabaseHelper.statusCompleted;
    }
  }

  Future<void> _load() async {
    if (AppState.currentUserId.value == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    List<Task> tasks;
    if (_isAllTasks) {
      tasks = await TaskService.searchTasks(
        status: _statusCode,
        sort: _sort,
      );
      final lists = await ListService.loadLists();
      final active = lists.fold(0, (s, l) => s + l.activeCount);
      final done = lists.fold(0, (s, l) => s + l.completedCount);
      _list = _list.copyWith(activeCount: active, completedCount: done);
    } else if (_list.dbId != null) {
      tasks = await TaskService.getTasksInList(
        _list.dbId!,
        status: _statusCode,
        sort: _sort,
      );
      final lists = await ListService.loadLists();
      for (final item in lists) {
        if (item.id == _list.id) {
          _list = item;
          break;
        }
      }
    } else {
      tasks = const [];
    }

    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    final added = await Navigator.of(context).pushNamed(
      Routes.addTask,
      arguments: _isAllTasks ? null : _list,
    );
    if (added == true) await _load();
  }

  Future<void> _openTask(Task task) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TaskDetailsScreen(taskId: task.id)),
    );
    await _load();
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
          await ListService.updateList(
            _list,
            newName: draft.name,
            newColor: draft.color,
          );
        }
        await _load();
      case ChangeColorOption(:final color):
        if (_list.dbId != null) {
          await ListService.changeListColor(_list, color);
        }
        await _load();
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
        if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: const TamamLogo(size: 36),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Sort tasks',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (value) {
              setState(() => _sort = value);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: DatabaseHelper.sortDueDate,
                child: Text('Sort by due date'),
              ),
              PopupMenuItem(
                value: DatabaseHelper.sortPriority,
                child: Text('Sort by priority'),
              ),
              PopupMenuItem(
                value: DatabaseHelper.sortNewest,
                child: Text('Sort by newest'),
              ),
              PopupMenuItem(
                value: DatabaseHelper.sortTitle,
                child: Text('Sort by title'),
              ),
            ],
          ),
          if (!_isAllTasks)
            IconButton(
              tooltip: 'List options',
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: _openOptions,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTask,
        child: const Icon(Icons.add_rounded),
      ),
      bottomNavigationBar: const TamamBottomNav(
        selectedIndex: TamamBottomNav.lists,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _list.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_list.activeCount} active · ${_list.completedCount} completed',
                  style: textTheme.bodyMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_ListTabFilter>(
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
                      ButtonSegment(
                        value: _ListTabFilter.all,
                        label: Text('All'),
                      ),
                      ButtonSegment(
                        value: _ListTabFilter.active,
                        label: Text('Active'),
                      ),
                      ButtonSegment(
                        value: _ListTabFilter.completed,
                        label: Text('Completed'),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (s) {
                      setState(() => _filter = s.first);
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _tasks.isEmpty
                ? EmptyListState(
                    title: _filter == _ListTabFilter.completed
                        ? 'No completed tasks yet'
                        : 'Nothing here yet',
                    message: _filter == _ListTabFilter.completed
                        ? 'Tasks you finish will show here.'
                        : 'Add your first task to this list.',
                    onAddTask:
                        _filter == _ListTabFilter.completed ? null : _addTask,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                      itemCount: _tasks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final task = _tasks[i];
                        return TaskTile(
                          task: task,
                          showListName: _isAllTasks,
                          onToggle: () async {
                            await toggleTaskWithPrompt(context, task);
                            await _load();
                          },
                          onTap: () => _openTask(task),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
