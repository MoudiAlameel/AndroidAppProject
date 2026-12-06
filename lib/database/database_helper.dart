import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/subtask.dart';
import '../models/task.dart';
import '../models/task_list.dart';
import '../models/user.dart';
import 'db_dates.dart';
import 'password_utils.dart';

/// our sqlite database (tamam.db) using sqflite.
///
/// it makes the 4 tables (users, lists, tasks, subtasks) and has a method for
/// basically every read/write the screens need. everything is async, e.g.
///
///   final db = DatabaseHelper.instance;
///   final userId = await db.registerUser('Ruby Ahmed', 'Ruby', 'ruby@student.edu', 'secret123');
///
/// dates are saved as text, see DbDates for the formats
class DatabaseHelper {
  // ---- db info ----
  static const String dbName = 'tamam.db';
  static const int dbVersion = 1;

  // ---- table + column names ----
  static const String tableUsers = 'users';
  static const String colUserId = 'user_id';
  static const String colFullName = 'full_name';
  static const String colDisplayName = 'display_name';
  static const String colEmail = 'email';
  static const String colPasswordHash = 'password_hash';
  static const String colPasswordSalt = 'password_salt';
  static const String colCreatedAt = 'created_at'; // lists and tasks have this too

  static const String tableLists = 'lists';
  static const String colListId = 'list_id';
  static const String colListName = 'name';
  static const String colListColor = 'color';
  static const String colListIcon = 'icon';
  static const String colIsInbox = 'is_inbox';

  static const String tableTasks = 'tasks';
  static const String colTaskId = 'task_id';
  static const String colTitle = 'title'; // subtasks use this too
  static const String colNotes = 'notes';
  static const String colDueDate = 'due_date';
  static const String colDueTime = 'due_time';
  static const String colPriority = 'priority';
  static const String colIsCompleted = 'is_completed';
  static const String colCompletedAt = 'completed_at';
  static const String colUpdatedAt = 'updated_at';

  static const String tableSubtasks = 'subtasks';
  static const String colSubtaskId = 'subtask_id';
  static const String colIsDone = 'is_done';
  static const String colPosition = 'position';

  // ---- filters + sort orders ----
  static const int statusAll = 0;
  static const int statusActive = 1;
  static const int statusCompleted = 2;

  static const int priorityAny = -1; // or Task.priorityLow / priorityNormal / priorityHigh
  static const int listAny = -1; // or a list id

  static const int sortDueDate = 0;
  static const int sortPriority = 1;
  static const int sortNewest = 2;
  static const int sortTitle = 3;
  static const int sortCompletedDate = 4;

  // ---- create table statements (same as schema.sql) ----
  static const String _createUsers = "CREATE TABLE users (user_id INTEGER PRIMARY KEY AUTOINCREMENT, "
      "full_name TEXT NOT NULL, display_name TEXT, email TEXT NOT NULL UNIQUE COLLATE NOCASE, "
      "password_hash TEXT NOT NULL, password_salt TEXT NOT NULL, "
      "created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')))";

  static const String _createLists = "CREATE TABLE lists (list_id INTEGER PRIMARY KEY AUTOINCREMENT, "
      "user_id INTEGER NOT NULL, name TEXT NOT NULL COLLATE NOCASE CHECK (length(trim(name)) BETWEEN 1 AND 30), "
      "color TEXT NOT NULL, icon TEXT, is_inbox INTEGER NOT NULL DEFAULT 0 CHECK (is_inbox IN (0, 1)), "
      "created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')), UNIQUE (user_id, name), "
      "FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE)";

  // each user gets exactly one inbox
  static const String _createIndexOneInbox =
      "CREATE UNIQUE INDEX idx_lists_one_inbox ON lists (user_id) WHERE is_inbox = 1";

  static const String _createTasks = "CREATE TABLE tasks (task_id INTEGER PRIMARY KEY AUTOINCREMENT, "
      "list_id INTEGER NOT NULL, title TEXT NOT NULL CHECK (length(trim(title)) > 0), notes TEXT, "
      "due_date TEXT, due_time TEXT, priority INTEGER NOT NULL DEFAULT 1 CHECK (priority IN (0, 1, 2)), "
      "is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)), completed_at TEXT, "
      "created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')), "
      "updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')), "
      "CHECK (due_time IS NULL OR due_date IS NOT NULL), "
      "CHECK ((is_completed = 0 AND completed_at IS NULL) OR (is_completed = 1 AND completed_at IS NOT NULL)), "
      "FOREIGN KEY (list_id) REFERENCES lists (list_id) ON DELETE CASCADE)";

  static const String _createIndexTasksList = "CREATE INDEX idx_tasks_list ON tasks (list_id)";
  static const String _createIndexTasksDue = "CREATE INDEX idx_tasks_due ON tasks (due_date)";
  static const String _createIndexTasksCompleted =
      "CREATE INDEX idx_tasks_completed ON tasks (is_completed, completed_at)";

  static const String _createSubtasks = "CREATE TABLE subtasks (subtask_id INTEGER PRIMARY KEY AUTOINCREMENT, "
      "task_id INTEGER NOT NULL, title TEXT NOT NULL CHECK (length(trim(title)) > 0), "
      "is_done INTEGER NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1)), position INTEGER NOT NULL DEFAULT 0, "
      "FOREIGN KEY (task_id) REFERENCES tasks (task_id) ON DELETE CASCADE)";

  static const String _createIndexSubtasksTask = "CREATE INDEX idx_subtasks_task ON subtasks (task_id)";

  static const List<String> _createStatements = [
    _createUsers,
    _createLists,
    _createIndexOneInbox,
    _createTasks,
    _createIndexTasksList,
    _createIndexTasksDue,
    _createIndexTasksCompleted,
    _createSubtasks,
    _createIndexSubtasksTask,
  ];

  // every task query joins the list so the task has its list name + color
  static const String _selectTasks = "SELECT t.*, l.name AS list_name, l.color AS list_color "
      "FROM tasks t JOIN lists l ON l.list_id = t.list_id ";

  // lists with their task counts ("8 active", "4 completed")
  static const String _selectLists = "SELECT l.*, "
      "(SELECT COUNT(*) FROM tasks t WHERE t.list_id = l.list_id AND t.is_completed = 0) AS active_count, "
      "(SELECT COUNT(*) FROM tasks t WHERE t.list_id = l.list_id AND t.is_completed = 1) AS completed_count "
      "FROM lists l ";

  // a task is overdue if it's open and "due_date due_time" (or the end of
  // the due day if there's no time) is before now
  static const String _overdueCondition = "t.is_completed = 0 AND t.due_date IS NOT NULL "
      "AND (t.due_date || ' ' || IFNULL(t.due_time, '23:59')) < ?";

  // ---- setup ----

  DatabaseHelper._();

  /// single shared instance for the whole app
  static final DatabaseHelper instance = DatabaseHelper._();

  Future<Database>? _opening;

  /// the open db. first call opens it (and creates tamam.db if it's not there)
  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), dbName);
    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        // sqlite doesn't enforce foreign keys unless you turn them on per connection
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final sql in _createStatements) {
          await db.execute(sql);
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // version 1 = first release. if we change the schema later we should ALTER
        // the tables, NOT drop them, or everyone loses their tasks
        await db.execute('DROP TABLE IF EXISTS subtasks');
        await db.execute('DROP TABLE IF EXISTS tasks');
        await db.execute('DROP TABLE IF EXISTS lists');
        await db.execute('DROP TABLE IF EXISTS users');
        for (final sql in _createStatements) {
          await db.execute(sql);
        }
      },
    );
  }

  /// closes the db (calling [database] again reopens it)
  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) {
      await (await opening).close();
    }
  }

  // ==================== USERS ====================
  // sign up, sign in, account, change password, delete account

  /// sign up. makes the account + its 4 starter lists in one transaction.
  /// returns the new user id, or -1 if the email is already taken
  Future<int> registerUser(String fullName, String? displayName, String email, String password) async {
    final cleanEmail = _normalizeEmail(email);
    if (await emailExists(cleanEmail)) {
      return -1;
    }
    final salt = PasswordUtils.newSalt();
    final values = <String, Object?>{
      colFullName: fullName.trim(),
      colDisplayName: _emptyToNull(displayName),
      colEmail: cleanEmail,
      colPasswordHash: await PasswordUtils.hashAsync(password, salt),
      colPasswordSalt: salt,
      colCreatedAt: DbDates.now(),
    };
    final db = await database;
    try {
      return await db.transaction((txn) async {
        final userId = await txn.insert(tableUsers, values);
        await _insertStarterLists(txn, userId);
        return userId;
      });
    } on DatabaseException {
      return -1;
    }
  }

  /// sign in. returns the user, or null if the email doesn't exist or the
  /// password is wrong
  Future<User?> loginUser(String email, String password) async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM users WHERE email = ?', [_normalizeEmail(email)]);
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final ok = await PasswordUtils.verifyAsync(
        password, row[colPasswordSalt] as String, row[colPasswordHash] as String);
    return ok ? User.fromMap(row) : null;
  }

  /// how many accounts are on this phone (0 on first launch)
  Future<int> countUsers() {
    return _count('SELECT COUNT(*) FROM users', []);
  }

  Future<User?> getUser(int userId) async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM users WHERE user_id = ?', [userId]);
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  /// sign up / edit profile: is this email already being used?
  Future<bool> emailExists(String email) async {
    return await _count('SELECT COUNT(*) FROM users WHERE email = ?', [_normalizeEmail(email)]) > 0;
  }

  /// account > edit profile. returns false if the new email belongs to
  /// someone else
  Future<bool> updateProfile(int userId, String fullName, String? displayName, String email) async {
    final cleanEmail = _normalizeEmail(email);
    final clash = await _count('SELECT COUNT(*) FROM users WHERE email = ? AND user_id <> ?', [cleanEmail, userId]);
    if (clash > 0) {
      return false;
    }
    final db = await database;
    final rows = await db.update(
      tableUsers,
      {colFullName: fullName.trim(), colDisplayName: _emptyToNull(displayName), colEmail: cleanEmail},
      where: '$colUserId = ?',
      whereArgs: [userId],
    );
    return rows > 0;
  }

  /// settings > edit name. only changes the display name ("Ruby")
  Future<bool> updateDisplayName(int userId, String? displayName) async {
    final db = await database;
    final rows = await db.update(tableUsers, {colDisplayName: _emptyToNull(displayName)},
        where: '$colUserId = ?', whereArgs: [userId]);
    return rows > 0;
  }

  /// account > change password. returns false if the current password is wrong
  Future<bool> changePassword(int userId, String currentPassword, String newPassword) async {
    final db = await database;
    final rows = await db.rawQuery('SELECT password_hash, password_salt FROM users WHERE user_id = ?', [userId]);
    if (rows.isEmpty) {
      return false;
    }
    final ok = await PasswordUtils.verifyAsync(
        currentPassword, rows.first[colPasswordSalt] as String, rows.first[colPasswordHash] as String);
    if (!ok) {
      return false;
    }
    final newSalt = PasswordUtils.newSalt();
    final updated = await db.update(
      tableUsers,
      {colPasswordHash: await PasswordUtils.hashAsync(newPassword, newSalt), colPasswordSalt: newSalt},
      where: '$colUserId = ?',
      whereArgs: [userId],
    );
    return updated > 0;
  }

  /// account > delete account. lists/tasks/subtasks get deleted too (cascade)
  Future<bool> deleteAccount(int userId) async {
    final db = await database;
    return await db.delete(tableUsers, where: '$colUserId = ?', whereArgs: [userId]) > 0;
  }

  // ==================== LISTS ====================
  // lists screen, new list, list options, list details

  /// lists screen: all the user's lists with counts, inbox at the end
  Future<List<TaskList>> getLists(int userId) async {
    final db = await database;
    final rows = await db.rawQuery("${_selectLists}WHERE l.user_id = ? ORDER BY l.is_inbox, l.list_id", [userId]);
    return rows.map(TaskList.fromMap).toList();
  }

  Future<TaskList?> getList(int listId) async {
    final db = await database;
    final rows = await db.rawQuery("${_selectLists}WHERE l.list_id = ?", [listId]);
    return rows.isEmpty ? null : TaskList.fromMap(rows.first);
  }

  /// id of the user's inbox (deleted lists dump their tasks here). -1 if none
  Future<int> getInboxId(int userId) async {
    final db = await database;
    final rows = await db.rawQuery('SELECT list_id FROM lists WHERE user_id = ? AND is_inbox = 1', [userId]);
    return rows.isEmpty ? -1 : rows.first[colListId] as int;
  }

  /// new list sheet. returns the new list id, or -1 if the name is empty,
  /// over 30 chars, or the user already has a list with that name
  Future<int> createList(int userId, String name, String color) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > TaskList.maxNameLength || await _listNameTaken(userId, cleanName, -1)) {
      return -1;
    }
    final db = await database;
    try {
      return await db.insert(tableLists, {
        colUserId: userId,
        colListName: cleanName,
        colListColor: color,
        colIsInbox: 0,
        colCreatedAt: DbDates.now(),
      });
    } on DatabaseException {
      return -1;
    }
  }

  /// list options > rename. can't rename the inbox
  Future<bool> renameList(int listId, String newName) async {
    final list = await getList(listId);
    final cleanName = newName.trim();
    if (list == null ||
        list.isInbox ||
        cleanName.isEmpty ||
        cleanName.length > TaskList.maxNameLength ||
        await _listNameTaken(list.userId, cleanName, listId)) {
      return false;
    }
    final db = await database;
    return await db.update(tableLists, {colListName: cleanName}, where: '$colListId = ?', whereArgs: [listId]) > 0;
  }

  /// list options > change color
  Future<bool> changeListColor(int listId, String color) async {
    final db = await database;
    return await db.update(tableLists, {colListColor: color}, where: '$colListId = ?', whereArgs: [listId]) > 0;
  }

  /// list options > delete. moves its tasks to the inbox first so nothing
  /// gets lost. returns false for the inbox (can't delete it) or a bad id
  Future<bool> deleteList(int listId) async {
    final list = await getList(listId);
    if (list == null || list.isInbox) {
      return false;
    }
    final inboxId = await getInboxId(list.userId);
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(tableTasks, {colListId: inboxId, colUpdatedAt: DbDates.now()},
          where: '$colListId = ?', whereArgs: [listId]);
      await txn.delete(tableLists, where: '$colListId = ?', whereArgs: [listId]);
    });
    return true;
  }

  // ==================== TASKS ====================
  // today, list details, add/edit task, task details, search, completed

  /// add task (save button). saves the task and its subtasks together.
  /// returns the new task id, or -1 if the title is empty or saving failed
  Future<int> addTask(Task task, List<Subtask> subtasks) async {
    if (task.title.trim().isEmpty) {
      return -1;
    }
    final now = DbDates.now();
    final values = _taskValues(task)
      ..[colIsCompleted] = 0
      ..[colCompletedAt] = null
      ..[colCreatedAt] = now
      ..[colUpdatedAt] = now;
    final db = await database;
    try {
      final taskId = await db.transaction((txn) async {
        final id = await txn.insert(tableTasks, values);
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

  /// edit task (save changes). updates the fields, and if subtasks isn't null
  /// it replaces the whole checklist (keeps the checked state from the objects)
  Future<bool> updateTask(Task task, List<Subtask>? subtasks) async {
    if (task.title.trim().isEmpty) {
      return false;
    }
    final values = _taskValues(task)..[colUpdatedAt] = DbDates.now();
    final db = await database;
    try {
      return await db.transaction((txn) async {
        final rows = await txn.update(tableTasks, values, where: '$colTaskId = ?', whereArgs: [task.id]);
        if (rows == 0) {
          return false;
        }
        if (subtasks != null) {
          await txn.delete(tableSubtasks, where: '$colTaskId = ?', whereArgs: [task.id]);
          await _insertSubtasks(txn, task.id, subtasks);
        }
        return true;
      });
    } on DatabaseException {
      return false;
    }
  }

  /// task details screen
  Future<Task?> getTask(int taskId) async {
    final found = await _queryTasks("${_selectTasks}WHERE t.task_id = ?", [taskId]);
    return found.isEmpty ? null : found.first;
  }

  /// today screen + week strip: tasks due on a date, open ones first
  Future<List<Task>> getTasksDueOn(int userId, String date) {
    return _queryTasks(
        "${_selectTasks}WHERE l.user_id = ? AND t.due_date = ? "
        "ORDER BY t.is_completed, t.due_time IS NULL, t.due_time, t.priority DESC, t.task_id",
        [userId, date]);
  }

  /// overdue banner > review: open tasks that are past due.
  /// pass DbDates.nowMinutes()
  Future<List<Task>> getOverdueTasks(int userId, String nowMinutes) {
    return _queryTasks("${_selectTasks}WHERE l.user_id = ? AND $_overdueCondition ORDER BY ${_orderBy(sortDueDate)}",
        [userId, nowMinutes]);
  }

  /// list details: the all / active / completed tabs and the sort menu
  Future<List<Task>> getTasksInList(int listId, {int status = statusAll, int sort = sortDueDate}) {
    return _queryTasks("${_selectTasks}WHERE t.list_id = ?${_statusCondition(status)} ORDER BY ${_orderBy(sort)}",
        [listId]);
  }

  /// all tasks / search + filters screen. all the filters are optional:
  ///   searchTasks(userId, text: 'mobile', status: statusActive, priority: Task.priorityHigh)
  Future<List<Task>> searchTasks(
    int userId, {
    String? text,
    int status = statusAll,
    int priority = priorityAny,
    int listId = listAny,
    int sort = sortDueDate,
  }) {
    final sql = StringBuffer("${_selectTasks}WHERE l.user_id = ?");
    final args = <Object?>[userId];
    if (text != null && text.trim().isNotEmpty) {
      sql.write(" AND (t.title LIKE ? ESCAPE '\\' OR t.notes LIKE ? ESCAPE '\\')");
      final pattern = '%${_escapeLike(text.trim())}%';
      args
        ..add(pattern)
        ..add(pattern);
    }
    sql.write(_statusCondition(status));
    if (priority != priorityAny) {
      sql.write(' AND t.priority = ?');
      args.add(priority);
    }
    if (listId != listAny) {
      sql.write(' AND t.list_id = ?');
      args.add(listId);
    }
    sql.write(' ORDER BY ${_orderBy(sort)}');
    return _queryTasks(sql.toString(), args);
  }

  /// mark as done. completeSubtasks: true is the "complete all" button,
  /// it checks off all the open subtasks too
  Future<bool> setTaskCompleted(int taskId, {bool completeSubtasks = false}) {
    return _markCompleted(taskId, DbDates.now(), completeSubtasks);
  }

  /// undo after reopening on the completed screen, puts the original
  /// completed time back
  Future<bool> restoreCompletion(int taskId, String completedAt) {
    return _markCompleted(taskId, completedAt, false);
  }

  /// completed tasks screen: tapping the check reopens the task
  Future<bool> reopenTask(int taskId) async {
    final db = await database;
    final rows = await db.update(
      tableTasks,
      {colIsCompleted: 0, colCompletedAt: null, colUpdatedAt: DbDates.now()},
      where: '$colTaskId = ?',
      whereArgs: [taskId],
    );
    return rows > 0;
  }

  /// delete task dialog. subtasks get deleted with it (cascade)
  Future<bool> deleteTask(int taskId) async {
    final db = await database;
    return await db.delete(tableTasks, where: '$colTaskId = ?', whereArgs: [taskId]) > 0;
  }

  /// settings > delete completed tasks. returns how many got deleted
  Future<int> deleteCompletedTasks(int userId) async {
    final db = await database;
    return db.delete(tableTasks,
        where: 'is_completed = 1 AND list_id IN (SELECT list_id FROM lists WHERE user_id = ?)', whereArgs: [userId]);
  }

  // ==================== SUBTASKS ====================
  // task details checklist

  Future<List<Subtask>> getSubtasks(int taskId) async {
    final db = await database;
    final rows = await db.rawQuery('SELECT * FROM subtasks WHERE task_id = ? ORDER BY position, subtask_id', [taskId]);
    return rows.map(Subtask.fromMap).toList();
  }

  /// check / uncheck one subtask
  Future<bool> setSubtaskDone(int subtaskId, bool done) async {
    final db = await database;
    final rows = await db.update(tableSubtasks, {colIsDone: done ? 1 : 0},
        where: '$colSubtaskId = ?', whereArgs: [subtaskId]);
    return rows > 0;
  }

  /// how many subtasks are still unchecked, used to decide if we show the
  /// "complete all" dialog
  Future<int> countOpenSubtasks(int taskId) {
    return _count('SELECT COUNT(*) FROM subtasks WHERE task_id = ? AND is_done = 0', [taskId]);
  }

  // ==================== TOTALS ====================
  // today header, "all tasks" on lists, completed tasks

  /// today header "3 of 8 tasks done": done + total for tasks due on that date
  Future<({int done, int total})> getDayProgress(int userId, String date) async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS total, IFNULL(SUM(t.is_completed), 0) AS done FROM tasks t '
        'JOIN lists l ON l.list_id = t.list_id WHERE l.user_id = ? AND t.due_date = ?',
        [userId, date]);
    return (done: rows.first['done'] as int, total: rows.first['total'] as int);
  }

  /// "17 active": open tasks across every list (overdue ones count too)
  Future<int> countActiveTasks(int userId) {
    return _count(
        'SELECT COUNT(*) FROM tasks t JOIN lists l ON l.list_id = t.list_id '
        'WHERE l.user_id = ? AND t.is_completed = 0',
        [userId]);
  }

  /// overdue banner "2 overdue tasks". pass DbDates.nowMinutes()
  Future<int> countOverdueTasks(int userId, String nowMinutes) {
    return _count(
        "SELECT COUNT(*) FROM tasks t JOIN lists l ON l.list_id = t.list_id WHERE l.user_id = ? AND $_overdueCondition",
        [userId, nowMinutes]);
  }

  /// completed screen "12 completed this week": tasks completed between two
  /// dates (both included)
  Future<int> countCompletedBetween(int userId, String fromDate, String toDate) {
    return _count(
        'SELECT COUNT(*) FROM tasks t JOIN lists l ON l.list_id = t.list_id '
        'WHERE l.user_id = ? AND t.is_completed = 1 AND date(t.completed_at) BETWEEN ? AND ?',
        [userId, fromDate, toDate]);
  }

  // ==================== SETTINGS ====================
  // reset app data

  /// settings > reset app data. deletes all the user's lists/tasks/subtasks
  /// and puts the 4 starter lists back. the account itself stays
  Future<void> resetUserData(int userId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableLists, where: '$colUserId = ?', whereArgs: [userId]);
      await _insertStarterLists(txn, userId);
    });
  }

  // ==================== helpers ====================

  // inside a transaction sqflite needs you to use txn and not the db,
  // so the helpers that run in one take a DatabaseExecutor
  Future<void> _insertStarterLists(DatabaseExecutor ex, int userId) async {
    await _insertListRow(ex, userId, 'Inbox', TaskList.colorSlate, TaskList.iconInbox, true);
    await _insertListRow(ex, userId, 'University', TaskList.colorBlue, TaskList.iconUniversity, false);
    await _insertListRow(ex, userId, 'Personal', TaskList.colorGreen, TaskList.iconPersonal, false);
    await _insertListRow(ex, userId, 'Shopping', TaskList.colorRed, TaskList.iconShopping, false);
  }

  Future<void> _insertListRow(
      DatabaseExecutor ex, int userId, String name, String color, String icon, bool inbox) async {
    await ex.insert(tableLists, {
      colUserId: userId,
      colListName: name,
      colListColor: color,
      colListIcon: icon,
      colIsInbox: inbox ? 1 : 0,
      colCreatedAt: DbDates.now(),
    });
  }

  Future<void> _insertSubtasks(DatabaseExecutor ex, int taskId, List<Subtask> subtasks) async {
    var position = 0;
    for (final subtask in subtasks) {
      if (subtask.title.trim().isEmpty) {
        continue; // skip empty subtask rows
      }
      await ex.insert(tableSubtasks, {
        colTaskId: taskId,
        colTitle: subtask.title.trim(),
        colIsDone: subtask.isDone ? 1 : 0,
        colPosition: position++,
      });
    }
  }

  Future<bool> _listNameTaken(int userId, String name, int exceptListId) async {
    return await _count('SELECT COUNT(*) FROM lists WHERE user_id = ? AND name = ? AND list_id <> ?',
            [userId, name, exceptListId]) >
        0;
  }

  Future<bool> _markCompleted(int taskId, String completedAt, bool completeSubtasks) async {
    final db = await database;
    return db.transaction((txn) async {
      // only open tasks can be completed, so double tapping doesn't overwrite
      // the original completed time
      final rows = await txn.update(
        tableTasks,
        {colIsCompleted: 1, colCompletedAt: completedAt, colUpdatedAt: DbDates.now()},
        where: '$colTaskId = ? AND $colIsCompleted = 0',
        whereArgs: [taskId],
      );
      if (rows > 0 && completeSubtasks) {
        await txn.update(tableSubtasks, {colIsDone: 1}, where: '$colTaskId = ?', whereArgs: [taskId]);
      }
      return rows > 0;
    });
  }

  Map<String, Object?> _taskValues(Task task) {
    final dueDate = _emptyToNull(task.dueDate);
    return <String, Object?>{
      colListId: task.listId,
      colTitle: task.title.trim(),
      colNotes: _emptyToNull(task.notes),
      colDueDate: dueDate,
      colDueTime: dueDate == null ? null : _emptyToNull(task.dueTime),
      colPriority: task.priority,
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

  static String _statusCondition(int status) {
    if (status == statusActive) {
      return ' AND t.is_completed = 0';
    }
    if (status == statusCompleted) {
      return ' AND t.is_completed = 1';
    }
    return '';
  }

  // only built from our sort constants, never from user input (no sql injection)
  static String _orderBy(int sort) {
    switch (sort) {
      case sortPriority:
        return 't.priority DESC, t.due_date IS NULL, t.due_date, t.due_time IS NULL, t.due_time, t.task_id';
      case sortNewest:
        return 't.created_at DESC, t.task_id DESC';
      case sortTitle:
        return 't.title COLLATE NOCASE, t.task_id';
      case sortCompletedDate:
        return 't.completed_at DESC, t.task_id DESC';
      default:
        // no due date goes last. same day = timed tasks first, then by priority
        return 't.due_date IS NULL, t.due_date, t.due_time IS NULL, t.due_time, t.priority DESC, t.task_id';
    }
  }

  // escape % and _ so searching "50%" finds "50%" and isn't a wildcard
  static String _escapeLike(String text) {
    return text.replaceAll('\\', '\\\\').replaceAll('%', '\\%').replaceAll('_', '\\_');
  }

  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  static String? _emptyToNull(String? text) {
    if (text == null || text.trim().isEmpty) {
      return null;
    }
    return text.trim();
  }
}
