import '../app_state.dart';
import '../database/database_helper.dart';
import '../database/db_dates.dart';
import '../models/subtask.dart';
import '../models/task.dart';
import 'list_service.dart';

/// Everything the screens do with tasks and subtasks.
///
/// It fills in the signed in user's id for the database, and after any
/// change it reloads the lists so the task counts on every screen update.
class TaskService {
  TaskService._();

  static DatabaseHelper get _db => DatabaseHelper.instance;

  // -- reading --

  static Future<Task?> getTask(int taskId) => _db.getTask(taskId);

  static Future<List<Subtask>> getSubtasks(int taskId) =>
      _db.getSubtasks(taskId);

  static Future<int> countOpenSubtasks(int taskId) =>
      _db.countOpenSubtasks(taskId);

  static Future<List<Task>> getTasksDueOn(DateTime date) async {
    final userId = AppState.userId;
    if (userId == null) return [];
    return _db.getTasksDueOn(userId, DbDates.formatDate(date));
  }

  static Future<List<Task>> getOverdueTasks() async {
    final userId = AppState.userId;
    if (userId == null) return [];
    return _db.getOverdueTasks(userId, DbDates.nowMinutes());
  }

  static Future<List<Task>> getTasksInList(int listId,
      {TaskStatus status = TaskStatus.all, TaskSort sort = TaskSort.dueDate}) {
    return _db.getTasksInList(listId, status: status, sort: sort);
  }

  /// Searches all of the user's tasks. Every filter is optional.
  static Future<List<Task>> searchTasks({
    String? text,
    TaskStatus status = TaskStatus.all,
    int? priority,
    TaskSort sort = TaskSort.dueDate,
  }) async {
    final userId = AppState.userId;
    if (userId == null) return [];
    return _db.searchTasks(userId,
        text: text, status: status, priority: priority, sort: sort);
  }

  /// Tasks that have a place picked on the map (open ones unless
  /// [includeCompleted]).
  static Future<List<Task>> getTasksWithLocation(
      {bool includeCompleted = false}) async {
    final userId = AppState.userId;
    if (userId == null) return [];
    return _db.getTasksWithLocation(userId, includeCompleted: includeCompleted);
  }

  // -- counting --

  static Future<({int done, int total})> getDayProgress(DateTime date) async {
    final userId = AppState.userId;
    if (userId == null) return (done: 0, total: 0);
    return _db.getDayProgress(userId, DbDates.formatDate(date));
  }

  static Future<int> countActiveTasks() async {
    final userId = AppState.userId;
    if (userId == null) return 0;
    return _db.countActiveTasks(userId);
  }

  static Future<int> countOverdueTasks() async {
    final userId = AppState.userId;
    if (userId == null) return 0;
    return _db.countOverdueTasks(userId, DbDates.nowMinutes());
  }

  static Future<int> countCompletedThisWeek() async {
    final userId = AppState.userId;
    if (userId == null) return 0;
    final monday = DbDates.formatDate(DbDates.startOfWeek(DateTime.now()));
    return _db.countCompletedBetween(userId, monday, DbDates.today());
  }

  // -- changing (each one reloads the lists afterwards) --

  /// Returns the new task id, or -1 if it could not be saved.
  static Future<int> addTask(Task task, List<Subtask> subtasks) async {
    final newId = await _db.addTask(task, subtasks);
    if (newId != -1) await ListService.loadLists();
    return newId;
  }

  static Future<bool> updateTask(Task task, List<Subtask> subtasks) async {
    return _reloadIf(await _db.updateTask(task, subtasks));
  }

  static Future<bool> completeTask(int taskId,
      {bool completeSubtasks = false}) async {
    return _reloadIf(
        await _db.setTaskCompleted(taskId, completeSubtasks: completeSubtasks));
  }

  static Future<bool> reopenTask(int taskId) async {
    return _reloadIf(await _db.reopenTask(taskId));
  }

  static Future<bool> restoreCompletion(int taskId, String completedAt) async {
    return _reloadIf(await _db.restoreCompletion(taskId, completedAt));
  }

  static Future<bool> deleteTask(int taskId) async {
    return _reloadIf(await _db.deleteTask(taskId));
  }

  static Future<bool> setSubtaskDone(int subtaskId, bool done) =>
      _db.setSubtaskDone(subtaskId, done);

  /// Returns how many tasks were deleted.
  static Future<int> deleteCompletedTasks() async {
    final userId = AppState.userId;
    if (userId == null) return 0;
    final deleted = await _db.deleteCompletedTasks(userId);
    await ListService.loadLists();
    return deleted;
  }

  static Future<bool> _reloadIf(bool changed) async {
    if (changed) await ListService.loadLists();
    return changed;
  }
}
