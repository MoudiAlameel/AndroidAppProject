import 'package:flutter/material.dart';

import '../database/db_dates.dart';
import '../models/task.dart';
import '../services/tamam_backend.dart';
import '../theme/tamam_theme.dart';
import 'tamam_dialogs.dart';

// toggles task done/open, and asks about open subtasks if any exist
Future<bool> toggleTaskWithPrompt(BuildContext context, Task task) async {
  if (task.isCompleted) {
    return TaskService.reopenTask(task.id);
  }

  final openSubtasks = await TaskService.countOpenSubtasks(task.id);
  var completeSubtasks = false;
  if (openSubtasks > 0 && context.mounted) {
    completeSubtasks = await showTamamConfirmDialog(
      context,
      icon: Icons.checklist_rounded,
      title: 'Complete all subtasks?',
      message:
          '$openSubtasks ${openSubtasks == 1 ? 'subtask is' : 'subtasks are'} '
          'not checked yet. Mark them done too?',
      confirmLabel: 'Complete all',
      destructive: false,
    );
  }

  return TaskService.completeTask(
    task.id,
    completeSubtasks: completeSubtasks,
  );
}

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onTap,
    this.showListName = true,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final bool showListName;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final listColor = task.listColor != null
        ? ListService.hexToColor(task.listColor!)
        : cs.primary;
    final overdue = task.isOverdue(DbDates.nowMinutes());

    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: overdue ? cs.error : cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onToggle,
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: task.isCompleted ? cs.primary : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: task.isCompleted
                            ? cs.primary
                            : (overdue ? cs.error : cs.outline),
                        width: 2,
                      ),
                    ),
                    child: task.isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            size: 17,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: textTheme.titleMedium?.copyWith(
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.isCompleted
                            ? cs.onSurfaceVariant
                            : cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (showListName && task.listName != null)
                          _MiniChip(
                            label: task.listName!,
                            color: listColor,
                          ),
                        if (task.hasDueDate)
                          Text(
                            _formatDue(task),
                            style: textTheme.bodySmall?.copyWith(
                              color: overdue ? cs.error : cs.onSurfaceVariant,
                              fontWeight: overdue
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        if (task.priority != Task.priorityNormal)
                          _MiniChip(
                            label: task.priorityLabel,
                            color: task.priority == Task.priorityHigh
                                ? TamamColors.error
                                : cs.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDue(Task t) {
    final date = t.dueDate ?? '';
    if (t.dueTime != null && t.dueTime!.isNotEmpty) {
      return '$date · ${t.dueTime}';
    }
    return date;
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
