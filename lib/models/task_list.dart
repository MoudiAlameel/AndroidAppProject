/// one list like University, Personal, Shopping or Inbox (row in the lists
/// table). called TaskList so it doesn't clash with dart's List
class TaskList {
  // the 6 colors on the new list sheet + the inbox color
  static const String colorGreen = '#1E7B65';
  static const String colorBlue = '#3D6FD9';
  static const String colorPurple = '#7E57C2';
  static const String colorOrange = '#E8873A';
  static const String colorRed = '#E05353';
  static const String colorYellow = '#D3A42B';
  static const String colorSlate = '#5B6B8A';
  static const List<String> pickerColors = [
    colorGreen,
    colorBlue,
    colorPurple,
    colorOrange,
    colorRed,
    colorYellow,
  ];

  // icon keys for the starter lists. lists the user makes don't get one (null)
  static const String iconInbox = 'inbox';
  static const String iconUniversity = 'school';
  static const String iconPersonal = 'leaf';
  static const String iconShopping = 'bag';

  static const int maxNameLength = 30;

  final int id;
  final int userId;
  String name;
  String color;
  final String? icon;
  final bool isInbox;
  final String createdAt;

  // set by DatabaseHelper when the lists load (not actual columns)
  final int activeCount;
  final int completedCount;

  TaskList({
    required this.id,
    required this.userId,
    required this.name,
    required this.color,
    this.icon,
    required this.isInbox,
    required this.createdAt,
    this.activeCount = 0,
    this.completedCount = 0,
  });

  factory TaskList.fromMap(Map<String, Object?> map) => TaskList(
        id: map['list_id'] as int,
        userId: map['user_id'] as int,
        name: map['name'] as String,
        color: map['color'] as String,
        icon: map['icon'] as String?,
        isInbox: (map['is_inbox'] as int) == 1,
        createdAt: map['created_at'] as String,
        activeCount: (map['active_count'] as int?) ?? 0,
        completedCount: (map['completed_count'] as int?) ?? 0,
      );

  /// the "8 active · 4 completed" line on the list details header
  String get countsLine => '$activeCount active · $completedCount completed';

  /// the color as an ARGB int so you can do Color(list.colorValue)
  int get colorValue => int.parse('FF${color.substring(1)}', radix: 16);
}
