import 'package:flutter/material.dart';

/// One list such as University, Personal, Shopping or Inbox (a row in the
/// `lists` table). Called TaskList so it doesn't clash with Dart's `List`.
class TaskList {
  /// The 6 colors you can pick for a list, saved in the database as "#RRGGBB".
  static const List<String> colors = [
    '#1D7A64', // green
    '#3A68B8', // blue
    '#7A5CC4', // purple
    '#E0803B', // orange
    '#D9534F', // red
    '#C9A227', // yellow
  ];
  static const String inboxColor = '#5B6B8A'; // slate, only used by Inbox

  static const int maxNameLength = 30;

  final int id;
  final int userId;
  String name;
  String color; // "#RRGGBB"

  /// Icon key for the starter lists ("inbox", "school", "leaf", "bag").
  /// Lists the user creates have no icon key (null).
  final String? icon;

  /// Every user has exactly one Inbox. It can't be renamed or deleted, and
  /// tasks from a deleted list move into it.
  final bool isInbox;

  // Not real columns: DatabaseHelper counts these when it loads the lists.
  final int activeCount;
  final int completedCount;

  TaskList({
    required this.id,
    required this.userId,
    required this.name,
    required this.color,
    this.icon,
    this.isInbox = false,
    this.activeCount = 0,
    this.completedCount = 0,
  });

  factory TaskList.fromMap(Map<String, Object?> map) => TaskList(
        id: map['list_id'] as int,
        userId: map['user_id'] as int,
        name: map['name'] as String,
        color: map['color'] as String,
        icon: map['icon'] as String?,
        isInbox: map['is_inbox'] == 1,
        activeCount: (map['active_count'] as int?) ?? 0,
        completedCount: (map['completed_count'] as int?) ?? 0,
      );

  int get totalCount => activeCount + completedCount;

  /// The list color as a Flutter [Color].
  Color get displayColor => colorFromHex(color);

  /// The icon shown on the list card.
  IconData get displayIcon {
    if (isInbox) return Icons.inbox_outlined;
    switch (icon) {
      case 'school':
        return Icons.school_outlined;
      case 'leaf':
        return Icons.eco_outlined;
      case 'bag':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.format_list_bulleted_rounded;
    }
  }
}

/// "#1D7A64" -> Color(0xFF1D7A64)
Color colorFromHex(String hex) {
  final digits = hex.replaceFirst('#', '');
  return Color(int.parse('FF$digits', radix: 16));
}

/// Color(0xFF1D7A64) -> "#1D7A64"
String colorToHex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
