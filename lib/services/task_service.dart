import '../app_state.dart';
import '../database/database_helper.dart';
import '../database/db_dates.dart';
import '../models/subtask.dart';
import '../models/task.dart';
import 'list_service.dart';

class TaskService {
  TaskService._();

  static DatabaseHelper get _db => DatabaseHelper.instance;

  static Future<List<Task>> getTodayTasks() => getTasksDueOn(DateTime.now());

  static Future<List<Task>> getTasksDueOn(DateTime date) async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return const [];
    return _db.getTasksDueOn(userId, DbDates.formatDate(date));
  }

  static Future<List<Task>> getOverdueTasks() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return const [];
    return _db.getOverdueTasks(userId, DbDates.nowMinutes());
  }

  static Future<List<Task>> getTasksInList(
    int listId, {
    int status = DatabaseHelper.statusAll,
    int sort = DatabaseHelper.sortDueDate,
  }) {
    return _db.getTasksInList(listId, status: status, sort: sort);
  }

  static Future<List<Task>> searchTasks({
    String? text,
    int status = DatabaseHelper.statusAll,
    int priority = DatabaseHelper.priorityAny,
    int listId = DatabaseHelper.listAny,
    int sort = DatabaseHelper.sortDueDate,
  }) async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return const [];
    return _db.searchTasks(
      userId,
      text: text,
      status: status,
      priority: priority,
      listId: listId,
      sort: sort,
    );
  }

  static Future<Task?> getTask(int taskId) => _db.getTask(taskId);

  static Future<int> addTask({
    required int listId,
    required String title,
    String? notes,
    String? dueDate,
    String? dueTime,
    int priority = Task.priorityNormal,
    List<Subtask> subtasks = const [],
  }) async {
    final task = Task(
      listId: listId,
      title: title,
      notes: notes,
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
    );
    final newId = await _db.addTask(task, subtasks);
    if (newId != -1) await ListService.loadLists(); // update list counts
    return newId;
  }

  static Future<bool> updateTask(Task task, {List<Subtask>? subtasks}) async {
    final ok = await _db.updateTask(task, subtasks);
    if (ok) await ListService.loadLists();
    return ok;
  }

  static Future<bool> completeTask(
    int taskId, {
    bool completeSubtasks = false,
  }) async {
    final ok = await _db.setTaskCompleted(
      taskId,
      completeSubtasks: completeSubtasks,
    );
    if (ok) await ListService.loadLists();
    return ok;
  }

  static Future<bool> reopenTask(int taskId) async {
    final ok = await _db.reopenTask(taskId);
    if (ok) await ListService.loadLists();
    return ok;
  }

  static Future<bool> restoreCompletion(int taskId, String completedAt) async {
    final ok = await _db.restoreCompletion(taskId, completedAt);
    if (ok) await ListService.loadLists();
    return ok;
  }

  static Future<bool> deleteTask(int taskId) async {
    final ok = await _db.deleteTask(taskId);
    if (ok) await ListService.loadLists();
    return ok;
  }

  static Future<int> deleteCompletedTasks() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return 0;

    final deletedCount = await _db.deleteCompletedTasks(userId);
    await ListService.loadLists();
    return deletedCount;
  }

  static Future<List<Subtask>> getSubtasks(int taskId) => _db.getSubtasks(taskId);

  static Future<bool> setSubtaskDone(int subtaskId, bool done) =>
      _db.setSubtaskDone(subtaskId, done);

  static Future<int> countOpenSubtasks(int taskId) =>
      _db.countOpenSubtasks(taskId);

  static Future<({int done, int total})> getTodayProgress() =>
      getDayProgress(DateTime.now());

  static Future<({int done, int total})> getDayProgress(DateTime date) async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return (done: 0, total: 0);
    return _db.getDayProgress(userId, DbDates.formatDate(date));
  }

  static Future<int> countActiveTasks() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return 0;
    return _db.countActiveTasks(userId);
  }

  static Future<int> countOverdueTasks() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return 0;
    return _db.countOverdueTasks(userId, DbDates.nowMinutes());
  }

  static Future<int> countCompletedThisWeek() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return 0;
    final today = DbDates.today();
    return _db.countCompletedBetween(userId, DbDates.startOfWeek(today), today);
  }
}
