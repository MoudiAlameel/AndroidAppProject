/// One checklist item inside a task (a row in the `subtasks` table).
class Subtask {
  final int id;
  final int taskId;
  String title;
  bool isDone;

  /// For a new subtask typed in the add/edit task form, e.g.
  /// `Subtask(title: 'Rehearse demo')`. The id is set by the database.
  Subtask({
    this.id = 0,
    this.taskId = 0,
    required this.title,
    this.isDone = false,
  });

  factory Subtask.fromMap(Map<String, Object?> map) => Subtask(
        id: map['subtask_id'] as int,
        taskId: map['task_id'] as int,
        title: map['title'] as String,
        isDone: map['is_done'] == 1,
      );
}
