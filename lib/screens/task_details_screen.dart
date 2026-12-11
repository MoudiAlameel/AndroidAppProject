import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/subtask.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../services/task_service.dart';
import '../theme/tamam_theme.dart';
import '../widgets/tamam_dialogs.dart';
import '../widgets/tamam_map.dart';
import '../widgets/tamam_widgets.dart';
import '../widgets/task_tile.dart';
import 'add_task_screen.dart';

/// One task: title, list, priority, due date, notes and its subtask
/// checklist, its place on a small map (if it has one), with Edit and
/// Delete buttons.
class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({super.key, required this.taskId});

  final int taskId;

  /// Opens this screen for a task and waits until the user comes back.
  static Future<void> open(BuildContext context, int taskId) {
    return Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TaskDetailsScreen(taskId: taskId)));
  }

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  Task? _task;
  List<Subtask> _subtasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final task = await TaskService.getTask(widget.taskId);
    final subtasks = task == null
        ? <Subtask>[]
        : await TaskService.getSubtasks(widget.taskId);
    if (!mounted) return;
    setState(() {
      _task = task;
      _subtasks = subtasks;
      _loading = false;
    });
  }

  Future<void> _toggleComplete() async {
    await toggleTaskWithPrompt(context, _task!);
    await _load();
  }

  Future<void> _toggleSubtask(Subtask subtask, bool done) async {
    await TaskService.setSubtaskDone(subtask.id, done);
    await _load();
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddTaskScreen(existingTask: _task)),
    );
    await _load();
  }

  Future<void> _delete() async {
    final task = _task!;
    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete task?',
      message: 'This deletes "${task.title}" and its subtasks.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;
    await TaskService.deleteTask(task.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final task = _task;
    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task')),
        body: const Center(child: Text('Task not found')),
      );
    }

    final listColor =
        task.listColor == null ? cs.primary : colorFromHex(task.listColor!);
    final strikeIfDone = task.isCompleted ? TextDecoration.lineThrough : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          IconButton(
              tooltip: 'Edit',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined)),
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
          TamamCard(
            radius: 18,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                        value: task.isCompleted,
                        onChanged: (_) => _toggleComplete()),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(task.title,
                            style: textTheme.headlineSmall
                                ?.copyWith(decoration: strikeIfDone)),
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
                              color: listColor, fontWeight: FontWeight.w700),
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
                        avatar:
                            const Icon(Icons.calendar_today_outlined, size: 16),
                        label: Text(task.dueLabel),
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
          if (task.hasLocation) ...[
            const SizedBox(height: 20),
            Text('Location', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            TamamCard(
              radius: 18,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 180,
                    child: TamamMap(
                      center: LatLng(task.latitude!, task.longitude!),
                      zoom: 16,
                      interactive: false,
                      children: [
                        MarkerLayer(markers: [
                          TamamPin.marker(
                            point: LatLng(task.latitude!, task.longitude!),
                            color: listColor,
                          ),
                        ]),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: Icon(Icons.place_outlined, color: listColor),
                    title: Text(task.locationLabel),
                    subtitle: Text('${task.latitude!.toStringAsFixed(5)}, '
                        '${task.longitude!.toStringAsFixed(5)}'),
                  ),
                ],
              ),
            ),
          ],
          if (_subtasks.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Subtasks', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            TamamCard(
              radius: 18,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final subtask in _subtasks) ...[
                    if (subtask != _subtasks.first)
                      Divider(height: 1, color: cs.outlineVariant),
                    CheckboxListTile(
                      value: subtask.isDone,
                      title: Text(
                        subtask.title,
                        style: TextStyle(
                            decoration: subtask.isDone
                                ? TextDecoration.lineThrough
                                : null),
                      ),
                      onChanged: (done) =>
                          _toggleSubtask(subtask, done ?? false),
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
