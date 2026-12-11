import 'package:flutter/material.dart';

import '../database/db_dates.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../services/task_service.dart';
import '../theme/tamam_theme.dart';
import 'tamam_dialogs.dart';
import 'tamam_widgets.dart';

/// Marks a task done (or reopens it if it's already done).
///
/// If the task still has unchecked subtasks, it first asks whether to check
/// them off too. Cancelling that question leaves the task as it was.
Future<void> toggleTaskWithPrompt(BuildContext context, Task task) async {
  if (task.isCompleted) {
    await TaskService.reopenTask(task.id);
    return;
  }

  final openSubtasks = await TaskService.countOpenSubtasks(task.id);
  if (openSubtasks > 0) {
    if (!context.mounted) return;
    final confirmed = await showTamamConfirmDialog(
      context,
      icon: Icons.checklist_rounded,
      title: 'Complete all subtasks?',
      message:
          '$openSubtasks ${openSubtasks == 1 ? 'subtask is' : 'subtasks are'} '
          'not checked yet. Mark them done too?',
      confirmLabel: 'Complete all',
      destructive: false,
    );
    if (!confirmed) return;
  }
  await TaskService.completeTask(task.id, completeSubtasks: openSubtasks > 0);
}

/// One task in a list: a round check button, the title, and small chips for
/// the list, due date and priority. Overdue tasks get a red border.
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
    final done = task.isCompleted;
    final overdue = task.isOverdue(DbDates.nowMinutes());

    final checkCircle = InkWell(
      onTap: onToggle,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: done ? cs.primary : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
                color: done ? cs.primary : (overdue ? cs.error : cs.outline),
                width: 2),
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
              : null,
        ),
      ),
    );

    return TamamCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: overdue ? cs.error : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          checkCircle,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: textTheme.titleMedium?.copyWith(
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? cs.onSurfaceVariant : cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (showListName && task.listName != null)
                      MiniChip(
                        label: task.listName!,
                        color: task.listColor == null
                            ? cs.primary
                            : colorFromHex(task.listColor!),
                      ),
                    if (task.hasDueDate)
                      Text(
                        task.dueLabel,
                        style: textTheme.bodySmall?.copyWith(
                          color: overdue ? cs.error : cs.onSurfaceVariant,
                          fontWeight:
                              overdue ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    if (task.priority != Task.priorityNormal)
                      MiniChip(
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
    );
  }
}

/// A small colored label, like "University" or "High".
class MiniChip extends StatelessWidget {
  const MiniChip({super.key, required this.label, required this.color});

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
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
