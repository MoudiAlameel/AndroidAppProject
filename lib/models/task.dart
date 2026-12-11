/// Which tasks to show: everything, only open ones, or only finished ones.
enum TaskStatus { all, active, completed }

/// How to order a list of tasks.
enum TaskSort { dueDate, priority, newest, title, completedDate }

/// One task (a row in the `tasks` table).
///
/// Dates are stored as text so SQLite can sort and compare them:
///   dueDate     "yyyy-MM-dd"           e.g. 2026-11-26
///   dueTime     "HH:mm"                e.g. 18:00
///   completedAt "yyyy-MM-dd HH:mm:ss"  e.g. 2026-11-26 16:40:00
///
/// A task can also have a place (shown on the Map tab): a name such as
/// "Library" plus the latitude and longitude picked on the map.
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
  String? locationName;
  double? latitude;
  double? longitude;

  // Read-only: filled in by joining the lists table, so a task tile can show
  // "University" in the right color without a second query.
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
    this.locationName,
    this.latitude,
    this.longitude,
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
        isCompleted: map['is_completed'] == 1,
        completedAt: map['completed_at'] as String?,
        createdAt: map['created_at'] as String?,
        updatedAt: map['updated_at'] as String?,
        locationName: map['location_name'] as String?,
        latitude: (map['latitude'] as num?)?.toDouble(),
        longitude: (map['longitude'] as num?)?.toDouble(),
        listName: map['list_name'] as String?,
        listColor: map['list_color'] as String?,
      );

  /// True if a place was picked on the map for this task.
  bool get hasLocation => latitude != null && longitude != null;

  /// The place name, or "Pinned location" if only a pin was dropped.
  String get locationLabel {
    if (!hasLocation) return '';
    final name = locationName?.trim() ?? '';
    return name.isEmpty ? 'Pinned location' : name;
  }

  bool get hasDueDate => dueDate != null && dueDate!.isNotEmpty;

  /// "2026-11-26 · 18:00", or just the date when there is no time.
  String get dueLabel {
    if (!hasDueDate) return '';
    if (dueTime == null || dueTime!.isEmpty) return dueDate!;
    return '$dueDate · $dueTime';
  }

  /// "Low", "Normal" or "High".
  String get priorityLabel {
    if (priority == priorityLow) return 'Low';
    if (priority == priorityHigh) return 'High';
    return 'Normal';
  }

  /// True if the task is still open and past due. A task with a date but no
  /// time only becomes overdue after that whole day is over.
  ///
  /// [nowMinutes] is the current time as "yyyy-MM-dd HH:mm"
  /// (from `DbDates.nowMinutes()`). Text comparison works because the format
  /// sorts in time order.
  bool isOverdue(String nowMinutes) {
    if (isCompleted || !hasDueDate) return false;
    final due = '$dueDate ${dueTime ?? '23:59'}';
    return due.compareTo(nowMinutes) < 0;
  }
}
