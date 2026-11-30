/// One checklist item inside a task (a row of the subtasks table).
class Subtask {
  final int id;
  final int taskId;
  String title;
  bool isDone;
  final int position; // order in the checklist, starting at 0

  /// For a new subtask typed into the Add / edit task form: Subtask(title: 'Rehearse demo').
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
