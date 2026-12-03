import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/task.dart';
import '../services/tamam_backend.dart';
import '../widgets/task_tile.dart';
import 'empty_list_screen.dart';
import 'task_details_screen.dart';

class CompletedTasksScreen extends StatefulWidget {
  const CompletedTasksScreen({super.key});

  @override
  State<CompletedTasksScreen> createState() => _CompletedTasksScreenState();
}

class _CompletedTasksScreenState extends State<CompletedTasksScreen> {
  List<Task> _tasks = const [];
  int _weekCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tasks = await TaskService.searchTasks(
      status: DatabaseHelper.statusCompleted,
      sort: DatabaseHelper.sortCompletedDate,
    );
    final week = await TaskService.countCompletedThisWeek();
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _weekCount = week;
      _loading = false;
    });
  }

  Future<void> _reopen(Task task) async {
    final oldCompletedAt = task.completedAt;
    await TaskService.reopenTask(task.id);
    await _load();

    if (!mounted || oldCompletedAt == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Reopened "${task.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await TaskService.restoreCompletion(task.id, oldCompletedAt);
              await _load();
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Completed tasks')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tasks.isEmpty
          ? const EmptyListState(
              title: 'No completed tasks yet',
              message: 'Tasks you finish will show up here.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '$_weekCount completed this week',
                    style: textTheme.titleMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _tasks.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  TaskTile(
                    task: _tasks[i],
                    onToggle: () => _reopen(_tasks[i]),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              TaskDetailsScreen(taskId: _tasks[i].id),
                        ),
                      );
                      await _load();
                    },
                  ),
                ],
              ],
            ),
    );
  }
}
