import 'package:flutter/material.dart';

import '../app_state.dart';
import '../database/database_helper.dart';
import '../models/task_list.dart' as db;
import '../theme/tamam_theme.dart';

class ListService {
  ListService._();

  static Future<List<TaskList>> loadLists() async {
    final userId = AppState.currentUserId.value;
    if (userId == null) {
      AppState.lists.value = const [];
      return const [];
    }

    final dbLists = await DatabaseHelper.instance.getLists(userId);
    final uiLists = <TaskList>[];
    for (final item in dbLists) {
      uiLists.add(toUiList(item));
    }

    AppState.lists.value = uiLists;
    return uiLists;
  }

  static Future<TaskList?> createList(String name, Color color) async {
    final userId = AppState.currentUserId.value;
    if (userId == null) return null;

    final newId = await DatabaseHelper.instance.createList(
      userId,
      name,
      colorToHex(color),
    );
    if (newId == -1) return null;

    final lists = await loadLists();
    for (final list in lists) {
      if (list.id == newId.toString()) {
        return list;
      }
    }
    return null;
  }

  static Future<bool> updateList(
    TaskList list, {
    required String newName,
    required Color newColor,
  }) async {
    final listId = list.dbId;
    if (listId == null) return false;

    final dbHelper = DatabaseHelper.instance;
    if (!list.isDefault && newName.trim() != list.name) {
      final ok = await dbHelper.renameList(listId, newName);
      if (!ok) return false;
    }

    if (newColor.toARGB32() != list.color.toARGB32()) {
      final ok = await dbHelper.changeListColor(listId, colorToHex(newColor));
      if (!ok) return false;
    }

    await loadLists();
    return true;
  }

  static Future<bool> changeListColor(TaskList list, Color newColor) async {
    final listId = list.dbId;
    if (listId == null) return false;

    final ok = await DatabaseHelper.instance.changeListColor(
      listId,
      colorToHex(newColor),
    );
    if (ok) await loadLists();
    return ok;
  }

  static Future<bool> deleteList(TaskList list) async {
    final listId = list.dbId;
    if (listId == null || list.isDefault) return false;

    final ok = await DatabaseHelper.instance.deleteList(listId);
    if (ok) await loadLists();
    return ok;
  }

  static TaskList toUiList(db.TaskList row) {
    return TaskList(
      id: row.id.toString(),
      name: row.name,
      color: hexToColor(row.color),
      icon: iconFromKey(row.icon, isInbox: row.isInbox),
      isDefault: row.isInbox,
      activeCount: row.activeCount,
      completedCount: row.completedCount,
    );
  }

  // Color -> #RRGGBB for sqlite
  static String colorToHex(Color color) {
    final argb = color.toARGB32();
    final rgb = (argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${rgb.toUpperCase()}';
  }

  static Color hexToColor(String hex) {
    var clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    final parsed = int.tryParse(clean, radix: 16);
    return parsed == null ? TamamColors.primary : Color(parsed);
  }

  static IconData iconFromKey(String? iconKey, {bool isInbox = false}) {
    if (isInbox || iconKey == db.TaskList.iconInbox) {
      return Icons.inbox_outlined;
    }
    if (iconKey == db.TaskList.iconUniversity) return Icons.school_outlined;
    if (iconKey == db.TaskList.iconPersonal) return Icons.eco_outlined;
    if (iconKey == db.TaskList.iconShopping) return Icons.shopping_bag_outlined;
    return Icons.format_list_bulleted_rounded;
  }
}
