import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../routes.dart';
import '../services/task_service.dart';
import '../widgets/list_sheets.dart';
import '../widgets/tamam_nav.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'task_details_screen.dart';

/// The tasks in one list, with All / Active / Completed tabs and a sort menu.
///
/// Pass `list: null` to show "All tasks" from every list.
class ListDetailsScreen extends StatefulWidget {
  const ListDetailsScreen({super.key, required this.list});

  final TaskList? list;

  @override
  State<ListDetailsScreen> createState() => _ListDetailsScreenState();
}

class _ListDetailsScreenState extends State<ListDetailsScreen> {
  TaskStatus _filter = TaskStatus.active;
  TaskSort _sort = TaskSort.dueDate;
  List<Task> _tasks = [];
  bool _loading = true;

  bool get _isAllTasks => widget.list == null;

  @override
  void initState() {
    super.initState();
    AppState.lists.addListener(_load); // a task or this list changed somewhere
    _load();
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_load);
    super.dispose();
  }

  /// The latest copy of this list (with fresh name, color and counts).
  TaskList? get _currentList {
    for (final list in AppState.lists.value) {
      if (list.id == widget.list?.id) return list;
    }
    return widget.list;
  }

  Future<void> _load() async {
    final tasks = _isAllTasks
        ? await TaskService.searchTasks(status: _filter, sort: _sort)
        : await TaskService.getTasksInList(widget.list!.id,
            status: _filter, sort: _sort);
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    await Navigator.of(context)
        .pushNamed(Routes.addTask, arguments: _currentList);
    await _load();
  }

  Future<void> _openTask(Task task) async {
    await TaskDetailsScreen.open(context, task.id);
    await _load();
  }

  Future<void> _openOptions() async {
    final deleted = await showListOptions(context, _currentList!);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final list = _currentList;
    final name = list?.name ?? 'All tasks';
    final lists = AppState.lists.value;
    final activeCount = list?.activeCount ??
        lists.fold<int>(0, (sum, l) => sum + l.activeCount);
    final completedCount = list?.completedCount ??
        lists.fold<int>(0, (sum, l) => sum + l.completedCount);

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: const TamamLogo(size: 36),
        actions: [
          PopupMenuButton<TaskSort>(
            tooltip: 'Sort tasks',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (sort) {
              setState(() => _sort = sort);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: TaskSort.dueDate, child: Text('Sort by due date')),
              PopupMenuItem(
                  value: TaskSort.priority, child: Text('Sort by priority')),
              PopupMenuItem(
                  value: TaskSort.newest, child: Text('Sort by newest')),
              PopupMenuItem(
                  value: TaskSort.title, child: Text('Sort by title')),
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
      // the empty state has its own Add task button (except on the
      // Completed tab), so the floating one is hidden while it shows
      floatingActionButton: _showsEmptyAddButton
          ? null
          : FloatingActionButton(
              onPressed: _addTask, child: const Icon(Icons.add_rounded)),
      bottomNavigationBar:
          const TamamBottomNav(selectedIndex: TamamBottomNav.lists),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineLarge),
                const SizedBox(height: 4),
                Text(
                  '$activeCount active · $completedCount completed',
                  style: textTheme.bodyMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<TaskStatus>(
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
                      ButtonSegment(value: TaskStatus.all, label: Text('All')),
                      ButtonSegment(
                          value: TaskStatus.active, label: Text('Active')),
                      ButtonSegment(
                          value: TaskStatus.completed,
                          label: Text('Completed')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (selection) {
                      setState(() => _filter = selection.first);
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildTasks()),
        ],
      ),
    );
  }

  bool get _showsEmptyAddButton =>
      !_loading && _tasks.isEmpty && _filter != TaskStatus.completed;

  Widget _buildTasks() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_tasks.isEmpty) {
      final completedTab = _filter == TaskStatus.completed;
      return EmptyListState(
        title: completedTab ? 'No completed tasks yet' : 'Nothing here yet',
        message: completedTab
            ? 'Tasks you finish will show here.'
            : 'Add your first task to this list.',
        onAddTask: completedTab ? null : _addTask,
      );
    }

    return RefreshIndicator(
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
    );
  }
}
