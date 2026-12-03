import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/db_dates.dart';
import '../models/task.dart';
import '../routes.dart';
import '../services/tamam_backend.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'empty_list_screen.dart';
import 'task_details_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _selectedDate = DateTime.now();
  List<Task> _tasks = const [];
  List<Task> _overdue = const [];
  int _doneCount = 0;
  int _totalCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.lists.addListener(_onDataChanged);
    AppState.currentUserId.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_onDataChanged);
    AppState.currentUserId.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) _load();
  }

  Future<void> _load() async {
    if (AppState.currentUserId.value == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final tasks = await TaskService.getTasksDueOn(_selectedDate);
    final overdue = await TaskService.getOverdueTasks();
    final progress = await TaskService.getDayProgress(_selectedDate);

    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _overdue = overdue;
      _doneCount = progress.done;
      _totalCount = progress.total;
      _loading = false;
    });
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    String prefix = 'Good evening';
    if (hour < 12) {
      prefix = 'Good morning';
    } else if (hour < 17) {
      prefix = 'Good afternoon';
    }
    if (name.isEmpty) return prefix;
    return '$prefix, $name';
  }

  Future<void> _addTask() async {
    final added = await Navigator.of(context).pushNamed(Routes.addTask);
    if (added == true) await _load();
  }

  Future<void> _openTask(Task task) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TaskDetailsScreen(taskId: task.id)),
    );
    await _load();
  }

  Future<void> _showOverdueSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        builder: (context, controller) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Overdue tasks (${_overdue.length})',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  itemCount: _overdue.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final task = _overdue[i];
                    return TaskTile(
                      task: task,
                      onToggle: () async {
                        await toggleTaskWithPrompt(context, task);
                        if (context.mounted) Navigator.of(context).pop();
                        await _load();
                      },
                      onTap: () async {
                        Navigator.of(context).pop();
                        await _openTask(task);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<DateTime> _weekDays() {
    final monday = DateTime.parse(
      DbDates.startOfWeek(DbDates.formatDate(_selectedDate)),
    );
    return List.generate(
      7,
      (i) => DateTime(monday.year, monday.month, monday.day + i),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selectedKey = DbDates.formatDate(_selectedDate);
    final week = _weekDays();
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add task'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
            children: [
              Row(
                children: [
                  const TamamLogo(size: 38),
                  const Spacer(),
                  Text(
                    DbDates.today(),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ValueListenableBuilder<AppUser>(
                valueListenable: AppState.user,
                builder: (context, user, _) => Text(
                  _greeting(user.firstName),
                  style: textTheme.headlineLarge,
                ),
              ),
              const SizedBox(height: 14),
              // progress card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Day progress', style: textTheme.titleMedium),
                        Text(
                          '$_doneCount of $_totalCount done',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _totalCount == 0 ? 0 : _doneCount / _totalCount,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
              if (_overdue.isNotEmpty) ...[
                const SizedBox(height: 12),
                Material(
                  color: cs.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    leading: Icon(Icons.warning_amber_rounded, color: cs.error),
                    title: Text(
                      '${_overdue.length} overdue ${_overdue.length == 1 ? 'task' : 'tasks'}',
                      style: TextStyle(
                        color: cs.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: _showOverdueSheet,
                      child: const Text('Review'),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // week strip
              Row(
                children: [
                  for (var i = 0; i < week.length; i++)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final isSelected =
                              DbDates.formatDate(week[i]) == selectedKey;
                          return Padding(
                            padding: EdgeInsets.only(right: i < 6 ? 6 : 0),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() => _selectedDate = week[i]);
                                _load();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected ? cs.primary : cs.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? cs.primary
                                        : cs.outlineVariant,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      dayLabels[i],
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : cs.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${week[i].day}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? Colors.white
                                            : cs.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_tasks.isEmpty)
                EmptyListState(
                  title: 'No tasks for this day',
                  message: 'Enjoy the free time or add a new task.',
                  onAddTask: _addTask,
                )
              else
                for (var i = 0; i < _tasks.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  TaskTile(
                    task: _tasks[i],
                    onToggle: () async {
                      await toggleTaskWithPrompt(context, _tasks[i]);
                      await _load();
                    },
                    onTap: () => _openTask(_tasks[i]),
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
