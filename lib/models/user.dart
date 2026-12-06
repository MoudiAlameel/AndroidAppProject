/// one account (row in the users table).
/// we never keep the password in here, only DatabaseHelper sees the hash
class User {
  final int id;
  String fullName; // "Ruby Ahmed" (from sign up)
  String? displayName; // "Ruby" (optional, from welcome / settings)
  String email;
  final String createdAt; // yyyy-MM-dd HH:mm:ss

  User({
    required this.id,
    required this.fullName,
    this.displayName,
    required this.email,
    required this.createdAt,
  });

  factory User.fromMap(Map<String, Object?> map) => User(
        id: map['user_id'] as int,
        fullName: map['full_name'] as String,
        displayName: map['display_name'] as String?,
        email: map['email'] as String,
        createdAt: map['created_at'] as String,
      );

  /// name for greetings: display name if set, otherwise first word of full name
  String get shownName {
    final display = displayName?.trim() ?? '';
    if (display.isNotEmpty) {
      return display;
    }
    final full = fullName.trim();
    final space = full.indexOf(' ');
    return space > 0 ? full.substring(0, space) : full;
  }

  /// first letter for the avatar ("R")
  String get initial {
    final name = shownName;
    return name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
  }
}
