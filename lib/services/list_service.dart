import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/database_helper.dart';
import '../models/task_list.dart';

/// Creating, editing and deleting lists for the signed in user.
/// After every change it reloads [AppState.lists] so all screens update.
class ListService {
  ListService._();

  static DatabaseHelper get _db => DatabaseHelper.instance;

  /// Reads the user's lists from the database into [AppState.lists].
  static Future<List<TaskList>> loadLists() async {
    final userId = AppState.userId;
    final lists = userId == null ? <TaskList>[] : await _db.getLists(userId);
    AppState.lists.value = lists;
    return lists;
  }

  /// Returns false if the list could not be created (e.g. duplicate name).
  static Future<bool> createList(String name, Color color) async {
    final userId = AppState.userId;
    if (userId == null) return false;
    final newId = await _db.createList(userId, name, colorToHex(color));
    if (newId == -1) return false;
    await loadLists();
    return true;
  }

  /// Saves a new name and color. The Inbox keeps its name.
  static Future<bool> updateList(TaskList list,
      {required String name, required Color color}) async {
    if (!list.isInbox && name.trim() != list.name) {
      if (!await _db.renameList(list.id, name)) return false;
    }
    final hex = colorToHex(color);
    if (hex != list.color.toUpperCase()) {
      if (!await _db.changeListColor(list.id, hex)) return false;
    }
    await loadLists();
    return true;
  }

  static Future<bool> changeListColor(TaskList list, Color color) async {
    final ok = await _db.changeListColor(list.id, colorToHex(color));
    if (ok) await loadLists();
    return ok;
  }

  /// Deletes the list. Its tasks move to the Inbox.
  static Future<bool> deleteList(TaskList list) async {
    if (list.isInbox) return false;
    final ok = await _db.deleteList(list.id);
    if (ok) await loadLists();
    return ok;
  }
}
