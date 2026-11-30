/// One task (a row of the tasks table).
/// Dates are stored as text: dueDate "yyyy-MM-dd", dueTime "HH:mm",
/// completedAt / createdAt / updatedAt "yyyy-MM-dd HH:mm:ss".
class Task {
  static const int priorityLow = 0;
  static const int priorityNormal = 1;
  static const int priorityHigh = 2;

  int id;
  int listId;
  String title;
  String? notes;
  String? dueDate;
  String? dueTime;
  int priority;
  bool isCompleted;
  String? completedAt;
  String? createdAt;
  String? updatedAt;

  // Read-only extras filled by a JOIN with the lists table (for "University · 2:00 PM" and the chip colour).
  String? listName;
  String? listColor;

  Task({
    this.id = 0,
    required this.listId,
    required this.title,
    this.notes,
    this.dueDate,
    this.dueTime,
    this.priority = priorityNormal,
    this.isCompleted = false,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
    this.listName,
    this.listColor,
  });

  factory Task.fromMap(Map<String, Object?> map) => Task(
        id: map['task_id'] as int,
        listId: map['list_id'] as int,
        title: map['title'] as String,
        notes: map['notes'] as String?,
        dueDate: map['due_date'] as String?,
        dueTime: map['due_time'] as String?,
        priority: map['priority'] as int,
        isCompleted: (map['is_completed'] as int) == 1,
        completedAt: map['completed_at'] as String?,
        createdAt: map['created_at'] as String?,
        updatedAt: map['updated_at'] as String?,
        listName: map['list_name'] as String?,
        listColor: map['list_color'] as String?,
      );

  bool get hasDueDate => dueDate != null && dueDate!.isNotEmpty;

  /// "Low", "Normal" or "High" for the priority chip.
  String get priorityLabel {
    if (priority == priorityLow) {
      return 'Low';
    }
    if (priority == priorityHigh) {
      return 'High';
    }
    return 'Normal';
  }

  /// True when the task is still open and its due moment has passed.
  /// A task with a date but no time is overdue only after that whole day ends.
  ///
  /// [nowMinutes] is the current time as "yyyy-MM-dd HH:mm" (DbDates.nowMinutes()).
  bool isOverdue(String nowMinutes) {
    if (isCompleted || !hasDueDate) {
      return false;
    }
    final due = '$dueDate ${dueTime ?? '23:59'}';
    return due.compareTo(nowMinutes) < 0;
  }
}
