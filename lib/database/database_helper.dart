import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/subtask.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../models/user.dart';
import 'db_dates.dart';
import 'password_utils.dart';

/// The app's SQLite database (tamam.db), using the sqflite package.
///
/// It creates 4 tables (users, lists, tasks, subtasks) and has one method for
/// each read or write the app needs. Every method is async:
///
///   final db = DatabaseHelper.instance;
///   final userId = await db.registerUser('Ruby Ahmed', 'Ruby', 'ruby@student.edu', 'secret123');
///
/// Dates are saved as text. See [DbDates] for the formats.
class DatabaseHelper {
  DatabaseHelper._();

  /// The one shared instance for the whole app (a "singleton").
  static final DatabaseHelper instance = DatabaseHelper._();

  // ---------------------------------------------------------------------------
  // Schema
  // ---------------------------------------------------------------------------

  static const List<String> _schema = [
    '''
    CREATE TABLE users (
      user_id       INTEGER PRIMARY KEY AUTOINCREMENT,
      full_name     TEXT NOT NULL,
      display_name  TEXT,
      email         TEXT NOT NULL UNIQUE COLLATE NOCASE,
      password_hash TEXT NOT NULL,
      password_salt TEXT NOT NULL,
      created_at    TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
    )''',
    '''
    CREATE TABLE lists (
      list_id    INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id    INTEGER NOT NULL,
      name       TEXT NOT NULL COLLATE NOCASE CHECK (length(trim(name)) BETWEEN 1 AND 30),
      color      TEXT NOT NULL,
      icon       TEXT,
      is_inbox   INTEGER NOT NULL DEFAULT 0 CHECK (is_inbox IN (0, 1)),
      created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
      UNIQUE (user_id, name),
      FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE
    )''',
    // each user can have only one inbox
    'CREATE UNIQUE INDEX idx_lists_one_inbox ON lists (user_id) WHERE is_inbox = 1',
    '''
    CREATE TABLE tasks (
      task_id      INTEGER PRIMARY KEY AUTOINCREMENT,
      list_id      INTEGER NOT NULL,
      title        TEXT NOT NULL CHECK (length(trim(title)) > 0),
      notes        TEXT,
      due_date     TEXT,
      due_time     TEXT,
      priority     INTEGER NOT NULL DEFAULT 1 CHECK (priority IN (0, 1, 2)),
      is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
      completed_at TEXT,
      created_at   TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
      updated_at   TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
      location_name TEXT,
      latitude     REAL CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
      longitude    REAL CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180),
      CHECK ((latitude IS NULL) = (longitude IS NULL)),
      CHECK (due_time IS NULL OR due_date IS NOT NULL),
      CHECK ((is_completed = 0 AND completed_at IS NULL) OR (is_completed = 1 AND completed_at IS NOT NULL)),
      FOREIGN KEY (list_id) REFERENCES lists (list_id) ON DELETE CASCADE
    )''',
    'CREATE INDEX idx_tasks_list ON tasks (list_id)',
    'CREATE INDEX idx_tasks_due ON tasks (due_date)',
    'CREATE INDEX idx_tasks_completed ON tasks (is_completed, completed_at)',
    '''
    CREATE TABLE subtasks (
      subtask_id INTEGER PRIMARY KEY AUTOINCREMENT,
      task_id    INTEGER NOT NULL,
      title      TEXT NOT NULL CHECK (length(trim(title)) > 0),
      is_done    INTEGER NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1)),
      position   INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (task_id) REFERENCES tasks (task_id) ON DELETE CASCADE
    )''',
    'CREATE INDEX idx_subtasks_task ON subtasks (task_id)',
  ];

  // Upgrade from version 1: the task location columns.
  static const List<String> _addLocationColumns = [
    'ALTER TABLE tasks ADD COLUMN location_name TEXT',
    'ALTER TABLE tasks ADD COLUMN latitude REAL',
    'ALTER TABLE tasks ADD COLUMN longitude REAL',
  ];

  // Every task query joins its list, so each Task knows its list name + color.
  static const String _selectTasks = '''
    SELECT t.*, l.name AS list_name, l.color AS list_color
    FROM tasks t JOIN lists l ON l.list_id = t.list_id ''';

  // Lists with their task counts ("8 active", "4 completed").
  static const String _selectLists = '''
    SELECT l.*,
      (SELECT COUNT(*) FROM tasks t WHERE t.list_id = l.list_id AND t.is_completed = 0) AS active_count,
      (SELECT COUNT(*) FROM tasks t WHERE t.list_id = l.list_id AND t.is_completed = 1) AS completed_count
    FROM lists l ''';

  // A task is overdue if it's open and "due_date due_time" is before now.
  // No time means it's due at the end of that day (23:59).
  static const String _isOverdue = '''
    t.is_completed = 0 AND t.due_date IS NOT NULL
    AND (t.due_date || ' ' || IFNULL(t.due_time, '23:59')) < ?''';

  // ---------------------------------------------------------------------------
  // Opening and closing
  // ---------------------------------------------------------------------------

  Future<Database>? _opening;

  /// The open database. The first call opens it (and creates tamam.db if
  /// it doesn't exist yet).
  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'tamam.db');
    return openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        // SQLite only enforces foreign keys if you turn them on per connection
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final sql in _schema) {
          await db.execute(sql);
        }
      },
      // Version 2 added a place to tasks (the Map feature). Old databases
      // get the new columns with ALTER TABLE, so nobody loses their tasks.
      // If the schema changes again, bump `version` and add another step.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          for (final sql in _addLocationColumns) {
            await db.execute(sql);
          }
        }
      },
    );
  }

  /// Closes the database. Using [database] again reopens it.
  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) await (await opening).close();
  }

  // ---------------------------------------------------------------------------
  // Users: sign up, sign in, account
  // ---------------------------------------------------------------------------

  /// Creates the account and its 4 starter lists in one transaction.
  /// Returns the new user id, or -1 if the email is already taken.
  Future<int> registerUser(String fullName, String? displayName, String email,
      String password) async {
    final cleanEmail = _cleanEmail(email);
    if (await _count(
            'SELECT COUNT(*) FROM users WHERE email = ?', [cleanEmail]) >
        0) {
      return -1;
    }
    final salt = PasswordUtils.newSalt();
    final hash = await PasswordUtils.hashAsync(password, salt);
    final db = await database;
    try {
      return await db.transaction((txn) async {
        final userId = await txn.insert('users', {
          'full_name': fullName.trim(),
          'display_name': _emptyToNull(displayName),
          'email': cleanEmail,
          'password_hash': hash,
          'password_salt': salt,
          'created_at': DbDates.now(),
        });
        await _insertStarterLists(txn, userId);
        return userId;
      });
    } on DatabaseException {
      return -1;
    }
  }

  /// Returns the user, or null if the email doesn't exist or the password
  /// is wrong.
  Future<User?> loginUser(String email, String password) async {
    final db = await database;
    final rows = await db
        .query('users', where: 'email = ?', whereArgs: [_cleanEmail(email)]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final ok = await PasswordUtils.verifyAsync(password,
        row['password_salt'] as String, row['password_hash'] as String);
    return ok ? User.fromMap(row) : null;
  }

  /// How many accounts exist on this phone (0 on first launch).
  Future<int> countUsers() => _count('SELECT COUNT(*) FROM users', []);

  Future<User?> getUser(int userId) async {
    final db = await database;
    final rows =
        await db.query('users', where: 'user_id = ?', whereArgs: [userId]);
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  /// Edit profile. Returns false if the new email belongs to someone else.
  Future<bool> updateProfile(
      int userId, String fullName, String? displayName, String email) async {
    final cleanEmail = _cleanEmail(email);
    final taken = await _count(
        'SELECT COUNT(*) FROM users WHERE email = ? AND user_id <> ?',
        [cleanEmail, userId]);
    if (taken > 0) return false;
    final db = await database;
    final changed = await db.update(
      'users',
      {
        'full_name': fullName.trim(),
        'display_name': _emptyToNull(displayName),
        'email': cleanEmail
      },
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return changed > 0;
  }

  /// Returns false if the current password is wrong.
  Future<bool> changePassword(
      int userId, String currentPassword, String newPassword) async {
    final db = await database;
    final rows =
        await db.query('users', where: 'user_id = ?', whereArgs: [userId]);
    if (rows.isEmpty) return false;
    final ok = await PasswordUtils.verifyAsync(
        currentPassword,
        rows.first['password_salt'] as String,
        rows.first['password_hash'] as String);
    if (!ok) return false;

    final newSalt = PasswordUtils.newSalt();
    final changed = await db.update(
      'users',
      {
        'password_hash': await PasswordUtils.hashAsync(newPassword, newSalt),
        'password_salt': newSalt
      },
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return changed > 0;
  }

  /// Deletes the account. Its lists, tasks and subtasks go too (ON DELETE CASCADE).
  Future<bool> deleteAccount(int userId) async {
    final db = await database;
    return await db.delete('users', where: 'user_id = ?', whereArgs: [userId]) >
        0;
  }

  // ---------------------------------------------------------------------------
  // Lists
  // ---------------------------------------------------------------------------

  /// All of the user's lists with their counts. Inbox comes last.
  Future<List<TaskList>> getLists(int userId) async {
    final db = await database;
    final rows = await db.rawQuery(
        '${_selectLists}WHERE l.user_id = ? ORDER BY l.is_inbox, l.list_id',
        [userId]);
    return rows.map(TaskList.fromMap).toList();
  }

  Future<TaskList?> getList(int listId) async {
    final db = await database;
    final rows =
        await db.rawQuery('${_selectLists}WHERE l.list_id = ?', [listId]);
    return rows.isEmpty ? null : TaskList.fromMap(rows.first);
  }

  /// The id of the user's Inbox, or -1 if there is none.
  Future<int> getInboxId(int userId) async {
    final db = await database;
    final rows = await db.query('lists',
        where: 'user_id = ? AND is_inbox = 1', whereArgs: [userId]);
    return rows.isEmpty ? -1 : rows.first['list_id'] as int;
  }

  /// Returns the new list id, or -1 if the name is empty, too long, or the
  /// user already has a list with that name.
  Future<int> createList(int userId, String name, String color) async {
    final cleanName = name.trim();
    if (!await _isValidListName(userId, cleanName, exceptListId: -1)) return -1;
    final db = await database;
    try {
      return await db.insert('lists', {
        'user_id': userId,
        'name': cleanName,
        'color': color,
        'is_inbox': 0,
        'created_at': DbDates.now(),
      });
    } on DatabaseException {
      return -1;
    }
  }

  /// Renames a list. The Inbox can't be renamed.
  Future<bool> renameList(int listId, String newName) async {
    final list = await getList(listId);
    final cleanName = newName.trim();
    if (list == null || list.isInbox) return false;
    if (!await _isValidListName(list.userId, cleanName, exceptListId: listId))
      return false;
    final db = await database;
    return await db.update('lists', {'name': cleanName},
            where: 'list_id = ?', whereArgs: [listId]) >
        0;
  }

  Future<bool> changeListColor(int listId, String color) async {
    final db = await database;
    return await db.update('lists', {'color': color},
            where: 'list_id = ?', whereArgs: [listId]) >
        0;
  }

  /// Deletes a list after moving its tasks to the Inbox, so nothing is lost.
  /// Returns false for the Inbox itself (can't delete it) or a bad id.
  Future<bool> deleteList(int listId) async {
    final list = await getList(listId);
    if (list == null || list.isInbox) return false;
    final inboxId = await getInboxId(list.userId);
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
          'tasks', {'list_id': inboxId, 'updated_at': DbDates.now()},
          where: 'list_id = ?', whereArgs: [listId]);
      await txn.delete('lists', where: 'list_id = ?', whereArgs: [listId]);
    });
    return true;
  }

  // ---------------------------------------------------------------------------
  // Tasks
  // ---------------------------------------------------------------------------

  /// Saves a new task and its subtasks together.
  /// Returns the new task id, or -1 if the title is empty or saving failed.
  Future<int> addTask(Task task, List<Subtask> subtasks) async {
    if (task.title.trim().isEmpty) return -1;
    final now = DbDates.now();
    final values = _taskValues(task)
      ..['is_completed'] = 0
      ..['completed_at'] = null
      ..['created_at'] = now
      ..['updated_at'] = now;
    final db = await database;
    try {
      final taskId = await db.transaction((txn) async {
        final id = await txn.insert('tasks', values);
        await _insertSubtasks(txn, id, subtasks);
        return id;
      });
      task
        ..id = taskId
        ..createdAt = now
        ..updatedAt = now;
      return taskId;
    } on DatabaseException {
      return -1;
    }
  }

  /// Saves changes to a task. If [subtasks] isn't null, it replaces the whole
  /// checklist (keeping each subtask's checked state).
  Future<bool> updateTask(Task task, List<Subtask>? subtasks) async {
    if (task.title.trim().isEmpty) return false;
    final values = _taskValues(task)..['updated_at'] = DbDates.now();
    final db = await database;
    try {
      return await db.transaction((txn) async {
        final changed = await txn.update('tasks', values,
            where: 'task_id = ?', whereArgs: [task.id]);
        if (changed == 0) return false;
        if (subtasks != null) {
          await txn
              .delete('subtasks', where: 'task_id = ?', whereArgs: [task.id]);
          await _insertSubtasks(txn, task.id, subtasks);
        }
        return true;
      });
    } on DatabaseException {
      return false;
    }
  }

  Future<Task?> getTask(int taskId) async {
    final found =
        await _queryTasks('${_selectTasks}WHERE t.task_id = ?', [taskId]);
    return found.isEmpty ? null : found.first;
  }

  /// Tasks due on [date] ("yyyy-MM-dd"), open ones first.
  Future<List<Task>> getTasksDueOn(int userId, String date) {
    return _queryTasks(
        '${_selectTasks}WHERE l.user_id = ? AND t.due_date = ? '
        'ORDER BY t.is_completed, t.due_time IS NULL, t.due_time, t.priority DESC, t.task_id',
        [userId, date]);
  }

  /// Open tasks that are past due. Pass `DbDates.nowMinutes()`.
  Future<List<Task>> getOverdueTasks(int userId, String nowMinutes) {
    return _queryTasks(
        '${_selectTasks}WHERE l.user_id = ? AND $_isOverdue ORDER BY ${_orderBy(TaskSort.dueDate)}',
        [userId, nowMinutes]);
  }

  Future<List<Task>> getTasksInList(int listId,
      {TaskStatus status = TaskStatus.all, TaskSort sort = TaskSort.dueDate}) {
    return _queryTasks(
        '${_selectTasks}WHERE t.list_id = ?${_statusFilter(status)} ORDER BY ${_orderBy(sort)}',
        [listId]);
  }

  /// Search across all the user's tasks. Every filter is optional:
  ///
  ///   searchTasks(userId, text: 'mobile', status: TaskStatus.active, priority: Task.priorityHigh)
  Future<List<Task>> searchTasks(
    int userId, {
    String? text,
    TaskStatus status = TaskStatus.all,
    int? priority,
    TaskSort sort = TaskSort.dueDate,
  }) {
    var sql = '${_selectTasks}WHERE l.user_id = ?';
    final args = <Object?>[userId];
    if (text != null && text.trim().isNotEmpty) {
      // escape % and _ so searching "50%" finds "50%" instead of being a wildcard
      final escaped = text
          .trim()
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      sql += r" AND (t.title LIKE ? ESCAPE '\' OR t.notes LIKE ? ESCAPE '\')";
      args.addAll(['%$escaped%', '%$escaped%']);
    }
    sql += _statusFilter(status);
    if (priority != null) {
      sql += ' AND t.priority = ?';
      args.add(priority);
    }
    sql += ' ORDER BY ${_orderBy(sort)}';
    return _queryTasks(sql, args);
  }

  /// The user's tasks that have a place, for the Map tab. With
  /// [includeCompleted] false only open tasks are returned.
  Future<List<Task>> getTasksWithLocation(int userId,
      {bool includeCompleted = false}) {
    final status = includeCompleted ? '' : ' AND t.is_completed = 0';
    return _queryTasks(
        '${_selectTasks}WHERE l.user_id = ? AND t.latitude IS NOT NULL$status '
        'ORDER BY ${_orderBy(TaskSort.dueDate)}',
        [userId]);
  }

  /// Marks a task done. With [completeSubtasks] it also checks off all its
  /// subtasks (the "Complete all" button).
  Future<bool> setTaskCompleted(int taskId, {bool completeSubtasks = false}) {
    return _markCompleted(taskId, DbDates.now(), completeSubtasks);
  }

  /// Undo for "reopen": marks the task done again with its original time.
  Future<bool> restoreCompletion(int taskId, String completedAt) {
    return _markCompleted(taskId, completedAt, false);
  }

  Future<bool> reopenTask(int taskId) async {
    final db = await database;
    final changed = await db.update(
      'tasks',
      {'is_completed': 0, 'completed_at': null, 'updated_at': DbDates.now()},
      where: 'task_id = ?',
      whereArgs: [taskId],
    );
    return changed > 0;
  }

  /// Deletes a task. Its subtasks go too (ON DELETE CASCADE).
  Future<bool> deleteTask(int taskId) async {
    final db = await database;
    return await db.delete('tasks', where: 'task_id = ?', whereArgs: [taskId]) >
        0;
  }

  /// Deletes every completed task of this user. Returns how many were deleted.
  Future<int> deleteCompletedTasks(int userId) async {
    final db = await database;
    return db.delete('tasks',
        where:
            'is_completed = 1 AND list_id IN (SELECT list_id FROM lists WHERE user_id = ?)',
        whereArgs: [userId]);
  }

  // ---------------------------------------------------------------------------
  // Subtasks
  // ---------------------------------------------------------------------------

  Future<List<Subtask>> getSubtasks(int taskId) async {
    final db = await database;
    final rows = await db.query('subtasks',
        where: 'task_id = ?',
        whereArgs: [taskId],
        orderBy: 'position, subtask_id');
    return rows.map(Subtask.fromMap).toList();
  }

  Future<bool> setSubtaskDone(int subtaskId, bool done) async {
    final db = await database;
    final changed = await db.update('subtasks', {'is_done': done ? 1 : 0},
        where: 'subtask_id = ?', whereArgs: [subtaskId]);
    return changed > 0;
  }

  /// How many subtasks are still unchecked. Used to decide whether to ask
  /// "Complete all subtasks?".
  Future<int> countOpenSubtasks(int taskId) {
    return _count(
        'SELECT COUNT(*) FROM subtasks WHERE task_id = ? AND is_done = 0',
        [taskId]);
  }

  // ---------------------------------------------------------------------------
  // Totals (Today header, Completed screen)
  // ---------------------------------------------------------------------------

  /// "3 of 8 done" for tasks due on [date].
  Future<({int done, int total})> getDayProgress(
      int userId, String date) async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS total, IFNULL(SUM(t.is_completed), 0) AS done FROM tasks t '
        'JOIN lists l ON l.list_id = t.list_id WHERE l.user_id = ? AND t.due_date = ?',
        [userId, date]);
    return (done: rows.first['done'] as int, total: rows.first['total'] as int);
  }

  /// Open tasks across every list (overdue ones count too).
  Future<int> countActiveTasks(int userId) {
    return _count(
        'SELECT COUNT(*) FROM tasks t JOIN lists l ON l.list_id = t.list_id '
        'WHERE l.user_id = ? AND t.is_completed = 0',
        [userId]);
  }

  /// Pass `DbDates.nowMinutes()`.
  Future<int> countOverdueTasks(int userId, String nowMinutes) {
    return _count(
        'SELECT COUNT(*) FROM tasks t JOIN lists l ON l.list_id = t.list_id '
        'WHERE l.user_id = ? AND $_isOverdue',
        [userId, nowMinutes]);
  }

  /// Tasks completed between two dates (both included).
  Future<int> countCompletedBetween(
      int userId, String fromDate, String toDate) {
    return _count(
        'SELECT COUNT(*) FROM tasks t JOIN lists l ON l.list_id = t.list_id '
        'WHERE l.user_id = ? AND t.is_completed = 1 AND date(t.completed_at) BETWEEN ? AND ?',
        [userId, fromDate, toDate]);
  }

  // ---------------------------------------------------------------------------
  // Reset
  // ---------------------------------------------------------------------------

  /// Deletes all of the user's lists, tasks and subtasks, then puts the 4
  /// starter lists back. The account itself stays.
  Future<void> resetUserData(int userId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('lists', where: 'user_id = ?', whereArgs: [userId]);
      await _insertStarterLists(txn, userId);
    });
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  // Inside a transaction sqflite needs you to use `txn` instead of `db`, so
  // helpers that run in one take a DatabaseExecutor (either works).
  Future<void> _insertStarterLists(DatabaseExecutor txn, int userId) async {
    final starters = [
      ('Inbox', TaskList.inboxColor, 'inbox', 1),
      ('University', TaskList.colors[1], 'school', 0), // blue
      ('Personal', TaskList.colors[0], 'leaf', 0), // green
      ('Shopping', TaskList.colors[4], 'bag', 0), // red
    ];
    for (final (name, color, icon, isInbox) in starters) {
      await txn.insert('lists', {
        'user_id': userId,
        'name': name,
        'color': color,
        'icon': icon,
        'is_inbox': isInbox,
        'created_at': DbDates.now(),
      });
    }
  }

  Future<void> _insertSubtasks(
      DatabaseExecutor txn, int taskId, List<Subtask> subtasks) async {
    var position = 0;
    for (final subtask in subtasks) {
      if (subtask.title.trim().isEmpty) continue; // skip empty rows
      await txn.insert('subtasks', {
        'task_id': taskId,
        'title': subtask.title.trim(),
        'is_done': subtask.isDone ? 1 : 0,
        'position': position++,
      });
    }
  }

  /// Not empty, not too long, and not already used by another of the user's lists.
  Future<bool> _isValidListName(int userId, String name,
      {required int exceptListId}) async {
    if (name.isEmpty || name.length > TaskList.maxNameLength) return false;
    final taken = await _count(
        'SELECT COUNT(*) FROM lists WHERE user_id = ? AND name = ? AND list_id <> ?',
        [userId, name, exceptListId]);
    return taken == 0;
  }

  Future<bool> _markCompleted(
      int taskId, String completedAt, bool completeSubtasks) async {
    final db = await database;
    return db.transaction((txn) async {
      // "AND is_completed = 0" so tapping twice doesn't overwrite the
      // original completed time
      final changed = await txn.update(
        'tasks',
        {
          'is_completed': 1,
          'completed_at': completedAt,
          'updated_at': DbDates.now()
        },
        where: 'task_id = ? AND is_completed = 0',
        whereArgs: [taskId],
      );
      if (changed > 0 && completeSubtasks) {
        await txn.update('subtasks', {'is_done': 1},
            where: 'task_id = ?', whereArgs: [taskId]);
      }
      return changed > 0;
    });
  }

  /// The task columns that the add and edit forms can change.
  Map<String, Object?> _taskValues(Task task) {
    final dueDate = _emptyToNull(task.dueDate);
    return {
      'list_id': task.listId,
      'title': task.title.trim(),
      'notes': _emptyToNull(task.notes),
      'due_date': dueDate,
      'due_time': dueDate == null ? null : _emptyToNull(task.dueTime),
      'priority': task.priority,
      // latitude and longitude are saved together or not at all
      'location_name':
          task.hasLocation ? _emptyToNull(task.locationName) : null,
      'latitude': task.hasLocation ? task.latitude : null,
      'longitude': task.hasLocation ? task.longitude : null,
    };
  }

  Future<List<Task>> _queryTasks(String sql, List<Object?> args) async {
    final db = await database;
    final rows = await db.rawQuery(sql, args);
    return rows.map(Task.fromMap).toList();
  }

  Future<int> _count(String sql, List<Object?> args) async {
    final db = await database;
    return Sqflite.firstIntValue(await db.rawQuery(sql, args)) ?? 0;
  }

  static String _statusFilter(TaskStatus status) {
    switch (status) {
      case TaskStatus.active:
        return ' AND t.is_completed = 0';
      case TaskStatus.completed:
        return ' AND t.is_completed = 1';
      case TaskStatus.all:
        return '';
    }
  }

  // Built only from the enum, never from user input, so no SQL injection.
  static String _orderBy(TaskSort sort) {
    switch (sort) {
      case TaskSort.dueDate:
        // no due date goes last; on the same day timed tasks come first
        return 't.due_date IS NULL, t.due_date, t.due_time IS NULL, t.due_time, t.priority DESC, t.task_id';
      case TaskSort.priority:
        return 't.priority DESC, t.due_date IS NULL, t.due_date, t.due_time IS NULL, t.due_time, t.task_id';
      case TaskSort.newest:
        return 't.created_at DESC, t.task_id DESC';
      case TaskSort.title:
        return 't.title COLLATE NOCASE, t.task_id';
      case TaskSort.completedDate:
        return 't.completed_at DESC, t.task_id DESC';
    }
  }

  static String _cleanEmail(String email) => email.trim().toLowerCase();

  static String? _emptyToNull(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    return text.trim();
  }
}
