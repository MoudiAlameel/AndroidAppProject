import 'package:flutter/material.dart';

import '../models/subtask.dart';
import '../models/task.dart';
import '../services/tamam_backend.dart';
import '../theme/tamam_theme.dart';
import '../widgets/tamam_dialogs.dart';
import 'add_task_screen.dart';

class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({super.key, required this.taskId});

  final int taskId;

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  Task? _task;
  List<Subtask> _subtasks = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final task = await TaskService.getTask(widget.taskId);
    final subs = task == null
        ? const <Subtask>[]
        : await TaskService.getSubtasks(widget.taskId);
    if (!mounted) return;
    setState(() {
      _task = task;
      _subtasks = subs;
      _loading = false;
    });
  }

  Future<void> _toggleComplete() async {
    final task = _task;
    if (task == null) return;
    if (task.isCompleted) {
      await TaskService.reopenTask(task.id);
    } else {
      final open = await TaskService.countOpenSubtasks(task.id);
      var all = false;
      if (open > 0 && mounted) {
        all = await showTamamConfirmDialog(
          context,
          icon: Icons.checklist_rounded,
          title: 'Complete all subtasks?',
          message: '$open subtasks are still open. Mark them done too?',
          confirmLabel: 'Complete all',
          destructive: false,
        );
      }
      await TaskService.completeTask(task.id, completeSubtasks: all);
    }
    await _load();
  }

  Future<void> _edit() async {
    final task = _task;
    if (task == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddTaskScreen(existingTask: task),
      ),
    );
    if (updated == true) await _load();
  }

  Future<void> _delete() async {
    final task = _task;
    if (task == null) return;
    final ok = await showTamamConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete task?',
      message: 'This deletes "${task.title}" and its subtasks.',
      confirmLabel: 'Delete',
    );
    if (!ok || !mounted) return;

    await TaskService.deleteTask(task.id);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final task = _task;
    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task')),
        body: const Center(child: Text('Task not found')),
      );
    }

    final listColor = task.listColor != null
        ? ListService.hexToColor(task.listColor!)
        : cs.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: _delete,
            icon: Icon(Icons.delete_outline_rounded, color: cs.error),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: task.isCompleted,
                      onChanged: (_) => _toggleComplete(),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          task.title,
                          style: textTheme.headlineSmall?.copyWith(
                            decoration: task.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (task.listName != null)
                      Chip(
                        backgroundColor: listColor.withValues(alpha: 0.14),
                        label: Text(
                          task.listName!,
                          style: TextStyle(
                            color: listColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    Chip(
                      label: Text('Priority: ${task.priorityLabel}'),
                      backgroundColor: task.priority == Task.priorityHigh
                          ? TamamColors.error.withValues(alpha: 0.14)
                          : null,
                    ),
                    if (task.hasDueDate)
                      Chip(
                        avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                        label: Text(
                          task.dueTime != null
                              ? '${task.dueDate} · ${task.dueTime}'
                              : task.dueDate!,
                        ),
                      ),
                  ],
                ),
                if (task.notes != null && task.notes!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Notes', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Text(task.notes!, style: textTheme.bodyLarge),
                ],
              ],
            ),
          ),
          if (_subtasks.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Subtasks', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _subtasks.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: cs.outlineVariant),
                    CheckboxListTile(
                      value: _subtasks[i].isDone,
                      title: Text(
                        _subtasks[i].title,
                        style: TextStyle(
                          decoration: _subtasks[i].isDone
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      onChanged: (done) async {
                        await TaskService.setSubtaskDone(
                          _subtasks[i].id,
                          done ?? false,
                        );
                        await _load();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
