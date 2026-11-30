import '../models/subtask.dart';
import '../models/task.dart';
import 'database_helper.dart';
import 'db_dates.dart';

/// Demo data, dated around the REAL current day, so the Today screen, the overdue banner
/// and the Completed tasks history look alive whenever it is loaded.
///
/// DemoAccount.ensureCreated() calls it once, on the first launch, for student@iau.edu.
///
/// Result (any day you run it): today has 8 tasks with 3 done, 2 tasks are overdue,
/// 17 tasks are active, and 14 tasks were completed over the last 6 days.
class SampleData {
  static const int _low = Task.priorityLow;
  static const int _normal = Task.priorityNormal;
  static const int _high = Task.priorityHigh;

  final DatabaseHelper _db;
  final DateTime _now;
  final DateTime _today;

  SampleData._(this._db, this._now) : _today = DateTime(_now.year, _now.month, _now.day);

  /// Loads the demo tasks for this account, dated around today.
  /// Returns false (and does nothing) if the account already has tasks.
  static Future<bool> load(int userId, {DateTime? now}) async {
    final db = DatabaseHelper.instance;
    final existing = await db.searchTasks(userId);
    if (existing.isNotEmpty) {
      return false;
    }
    await SampleData._(db, now ?? DateTime.now())._fill(userId);
    return true;
  }

  Future<void> _fill(int userId) async {
    final inbox = await _db.getInboxId(userId);
    final uni = await _listOrInbox(userId, 'University', inbox);
    final personal = await _listOrInbox(userId, 'Personal', inbox);
    final shopping = await _listOrInbox(userId, 'Shopping', inbox);

    // ---------- University: 8 open, 4 done ----------
    await _open(uni, 'Review mobile slides', 0, _laterToday('14:00'), _high, 'Lecture 8 (SQLite) and Lecture 9.', 3);
    await _open(uni, 'Submit lab', 0, _laterToday('17:00'), _high, null, 4);
    await _open(uni, 'Mobile project demo', 1, '18:00', _high,
        'Prepare the main app walkthrough and test task saving on the emulator.', 4,
        ['Finish interfaces', '+Test task saving', '+Rehearse demo']);
    await _open(uni, 'Email lab instructor', -2, '16:00', _normal, 'Ask about the lab 6 deadline.', 3); // overdue
    await _open(uni, 'Write report Chapter 2', 3, null, _high, 'Classes, SRS and SQLite tables.', 3,
        ['Classes', 'SRS', '+SQLite tables']);
    await _open(uni, 'Statistics quiz revision', 2, '10:00', _normal, null, 2);
    await _open(uni, 'Networking assignment 3', 6, '23:59', _normal, null, 1);
    await _open(uni, 'Read HCI chapter 6', null, null, _low, null, 3);
    await _done(uni, 'Print lab sheet', 0, '08:00', _normal, _earlierToday(60));
    await _done(uni, 'Database lecture notes', -1, null, _normal, _daysAgo(1, 20, 10));
    await _done(uni, 'Submit Java quiz', -2, '12:00', _high, _daysAgo(2, 11, 40));
    await _done(uni, 'Group meeting with team', -1, '13:00', _normal, _daysAgo(1, 14, 0));

    // ---------- Personal: 4 open, 5 done ----------
    await _open(personal, 'Pay phone bill', -1, null, _normal, null, 4); // overdue
    await _open(personal, 'Call grandmother', 0, _laterToday('19:00'), _normal, null, 2);
    await _open(personal, 'Book dentist appointment', null, null, _low, null, 3);
    await _open(personal, 'Plan weekend trip', 3, null, _low, null, 2);
    await _done(personal, 'Morning gym session', 0, '07:00', _normal, _earlierToday(90));
    await _done(personal, 'Laundry', -2, null, _low, _daysAgo(2, 18, 30));
    await _done(personal, 'Gym session', -1, '07:00', _normal, _daysAgo(1, 7, 45));
    await _done(personal, 'Clean desk', -1, null, _low, _daysAgo(1, 21, 0));
    await _done(personal, 'Renew gym membership', -4, null, _normal, _daysAgo(4, 17, 0));

    // ---------- Shopping: 3 open, 3 done ----------
    await _open(shopping, 'Buy notebooks', 0, null, _normal, null, 2);
    await _open(shopping, 'Buy printer ink', 2, null, _normal, null, 1);
    await _open(shopping, 'Groceries for the week', 3, null, _normal, null, 1, ['+Milk', '+Bread', '+Eggs', '+Fruit']);
    await _done(shopping, 'Buy A4 paper', 1, null, _normal, _earlierToday(30));
    await _done(shopping, 'Buy USB cable', -2, null, _low, _daysAgo(2, 17, 15));
    await _done(shopping, 'Coffee beans', -5, null, _low, _daysAgo(5, 18, 50));

    // ---------- Inbox: 2 open, 2 done ----------
    await _open(inbox, 'Reply to group chat about the report', 0, null, _low, null, 1);
    await _open(inbox, 'Ideas for graduation project', null, null, _low, 'Collect three topic ideas.', 3);
    await _done(inbox, 'Return library book', 0, null, _normal, _earlierToday(45));
    await _done(inbox, 'Charge power bank', null, null, _low, _daysAgo(1, 22, 30));
  }

  // ---------- helpers ----------

  /// An open task. Subtask titles starting with "+" are open; others are ticked.
  /// dueInDays: days from today (0 = today, -1 = yesterday), or null for no date.
  Future<void> _open(int listId, String title, int? dueInDays, String? time, int priority, String? notes,
      int createdDaysAgo,
      [List<String> subtasks = const []]) async {
    final id = await _add(listId, title, dueInDays, time, priority, notes, subtasks);
    final created = DateTime(_now.year, _now.month, _now.day - createdDaysAgo, 20, 15);
    await _backdate(id, created, null);
  }

  /// A task that was completed at completedAt.
  Future<void> _done(int listId, String title, int? dueInDays, String? time, int priority, DateTime completedAt) async {
    final id = await _add(listId, title, dueInDays, time, priority, null, const []);
    final completed = DbDates.formatTimestamp(completedAt);
    await _db.restoreCompletion(id, completed);
    await _backdate(id, completedAt.subtract(const Duration(days: 1)), completed);
  }

  Future<int> _add(int listId, String title, int? dueInDays, String? time, int priority, String? notes,
      List<String> subtasks) {
    final task = Task(listId: listId, title: title, priority: priority, notes: notes);
    if (dueInDays != null) {
      task.dueDate = DbDates.formatDate(DateTime(_today.year, _today.month, _today.day + dueInDays));
      task.dueTime = time;
    }
    final list = subtasks
        .map((s) => Subtask(title: s.startsWith('+') ? s.substring(1) : s, isDone: !s.startsWith('+')))
        .toList();
    return _db.addTask(task, list);
  }

  // Sample rows get believable "added" times instead of all being "just now".
  Future<void> _backdate(int taskId, DateTime createdAt, String? updatedAt) async {
    final created = DbDates.formatTimestamp(createdAt.isAfter(_now) ? _now : createdAt);
    final database = await _db.database;
    await database.update(
      DatabaseHelper.tableTasks,
      {DatabaseHelper.colCreatedAt: created, DatabaseHelper.colUpdatedAt: updatedAt ?? created},
      where: '${DatabaseHelper.colTaskId} = ?',
      whereArgs: [taskId],
    );
  }

  /// The given time if it is still ahead today; otherwise no time, so the task does not turn overdue.
  String? _laterToday(String time) {
    final parts = time.split(':');
    final at = DateTime(_today.year, _today.month, _today.day, int.parse(parts[0]), int.parse(parts[1]));
    return at.isAfter(_now) ? time : null;
  }

  /// A moment earlier today (never before midnight).
  DateTime _earlierToday(int minutesAgo) {
    final t = _now.subtract(Duration(minutes: minutesAgo));
    final midnight = DateTime(_today.year, _today.month, _today.day, 0, 1);
    final moment = t.isBefore(midnight) ? midnight.add(Duration(minutes: minutesAgo % 10)) : t;
    return DateTime(moment.year, moment.month, moment.day, moment.hour, moment.minute, moment.second);
  }

  DateTime _daysAgo(int days, int hour, int minute) =>
      DateTime(_today.year, _today.month, _today.day - days, hour, minute);

  Future<int> _listOrInbox(int userId, String name, int inbox) async {
    for (final list in await _db.getLists(userId)) {
      if (list.name.toLowerCase() == name.toLowerCase()) {
        return list.id;
      }
    }
    return inbox;
  }
}
