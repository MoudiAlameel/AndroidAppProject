/// one checklist item in a task (row in the subtasks table)
class Subtask {
  final int id;
  final int taskId;
  String title;
  bool isDone;
  final int position; // position in the checklist, starts at 0

  /// for a new subtask typed in the add/edit task form, e.g.
  /// Subtask(title: 'Rehearse demo')
  Subtask({
    this.id = 0,
    this.taskId = 0,
    required this.title,
    this.isDone = false,
    this.position = 0,
  });

  factory Subtask.fromMap(Map<String, Object?> map) => Subtask(
        id: map['subtask_id'] as int,
        taskId: map['task_id'] as int,
        title: map['title'] as String,
        isDone: (map['is_done'] as int) == 1,
        position: map['position'] as int,
      );
}
