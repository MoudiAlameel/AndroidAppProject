import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'task_details_screen.dart';

/// Every completed task, newest first. Tapping the check reopens a task,
/// with an Undo button in case it was a mistake.
class CompletedTasksScreen extends StatefulWidget {
  const CompletedTasksScreen({super.key});

  @override
  State<CompletedTasksScreen> createState() => _CompletedTasksScreenState();
}

class _CompletedTasksScreenState extends State<CompletedTasksScreen> {
  List<Task> _tasks = [];
  int _doneThisWeek = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tasks = await TaskService.searchTasks(
        status: TaskStatus.completed, sort: TaskSort.completedDate);
    final doneThisWeek = await TaskService.countCompletedThisWeek();
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _doneThisWeek = doneThisWeek;
      _loading = false;
    });
  }

  Future<void> _reopen(Task task) async {
    final completedAt = task.completedAt!; // remember it for Undo
    await TaskService.reopenTask(task.id);
    await _load();
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Reopened "${task.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await TaskService.restoreCompletion(task.id, completedAt);
              await _load();
            },
          ),
        ),
      );
  }

  Future<void> _openTask(Task task) async {
    await TaskDetailsScreen.open(context, task.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_tasks.isEmpty) {
      body = const EmptyListState(
        title: 'No completed tasks yet',
        message: 'Tasks you finish will show up here.',
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(16)),
            child: Text(
              '$_doneThisWeek completed this week',
              style:
                  textTheme.titleMedium?.copyWith(color: cs.onPrimaryContainer),
            ),
          ),
          const SizedBox(height: 14),
          for (final task in _tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TaskTile(
                  task: task,
                  onToggle: () => _reopen(task),
                  onTap: () => _openTask(task)),
            ),
        ],
      );
    }

    return Scaffold(
        appBar: AppBar(title: const Text('Completed tasks')), body: body);
  }
}
