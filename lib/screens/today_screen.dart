import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/db_dates.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../routes.dart';
import '../services/task_service.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'task_details_screen.dart';

/// Today tab: greeting, day progress, overdue banner, a Mon-Sun week strip,
/// and the tasks due on the selected day.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _selectedDate = DateTime.now();
  List<Task> _tasks = [];
  List<Task> _overdue = [];
  int _doneCount = 0;
  int _totalCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // reload whenever tasks change somewhere else (the lists reload after
    // every task change) or a different user signs in
    AppState.lists.addListener(_load);
    AppState.currentUser.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppState.lists.removeListener(_load);
    AppState.currentUser.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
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

  void _selectDay(DateTime day) {
    setState(() => _selectedDate = day);
    _load();
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    var greeting = 'Good evening';
    if (hour < 12) {
      greeting = 'Good morning';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
    }
    return name.isEmpty ? greeting : '$greeting, $name';
  }

  Future<void> _addTask() async {
    await Navigator.of(context).pushNamed(Routes.addTask);
    await _load();
  }

  Future<void> _openTask(Task task) async {
    await TaskDetailsScreen.open(context, task.id);
    await _load();
  }

  Future<void> _toggleTask(Task task) async {
    await toggleTaskWithPrompt(context, task);
    await _load();
  }

  Future<void> _showOverdueSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Overdue tasks (${_overdue.length})',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: _overdue.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final task = _overdue[i];
                    return TaskTile(
                      task: task,
                      onToggle: () async {
                        Navigator.of(sheetContext).pop();
                        await _toggleTask(task);
                      },
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // an empty day already has its own Add task button, so the floating
    // one only shows when there are tasks
    final showFab = _tasks.isNotEmpty;

    return Scaffold(
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              onPressed: _addTask,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add task'),
            )
          : null,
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
                  Text(DbDates.today(), style: textTheme.bodyMedium),
                ],
              ),
              const SizedBox(height: 18),
              ValueListenableBuilder<User?>(
                valueListenable: AppState.currentUser,
                builder: (_, user, __) => Text(_greeting(user?.firstName ?? ''),
                    style: textTheme.headlineLarge),
              ),
              const SizedBox(height: 14),

              // day progress
              TamamCard(
                radius: 18,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Day progress', style: textTheme.titleMedium),
                        Text('$_doneCount of $_totalCount done',
                            style: textTheme.bodyMedium),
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

              // overdue banner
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
                          color: cs.error, fontWeight: FontWeight.w700),
                    ),
                    trailing: TextButton(
                        onPressed: _showOverdueSheet,
                        child: const Text('Review')),
                  ),
                ),
              ],
              const SizedBox(height: 16),

              _WeekStrip(selectedDate: _selectedDate, onSelect: _selectDay),
              const SizedBox(height: 18),

              // tasks for the selected day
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
                for (final task in _tasks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TaskTile(
                        task: task,
                        onToggle: () => _toggleTask(task),
                        onTap: () => _openTask(task)),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 7 day buttons (Mon to Sun) for the week that [selectedDate] is in.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.selectedDate, required this.onSelect});

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelect;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final monday = DbDates.startOfWeek(selectedDate);
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 6 ? 6 : 0),
              child: _dayButton(context, i,
                  DateTime(monday.year, monday.month, monday.day + i)),
            ),
          ),
      ],
    );
  }

  Widget _dayButton(BuildContext context, int index, DateTime day) {
    final cs = Theme.of(context).colorScheme;
    final selected = DateUtils.isSameDay(day, selectedDate);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onSelect(day),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? cs.primary : cs.outlineVariant),
        ),
        child: Column(
          children: [
            Text(
              _dayLetters[index],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
