import 'package:flutter/widgets.dart';

/// One account (a row in the `users` table).
/// The password is never stored here; only DatabaseHelper sees its hash.
class User {
  final int id;
  final String fullName; // "Ruby Ahmed" (from sign up)
  final String? displayName; // "Ruby" (optional, from the welcome screen)
  final String email;

  const User({
    required this.id,
    required this.fullName,
    this.displayName,
    required this.email,
  });

  factory User.fromMap(Map<String, Object?> map) => User(
        id: map['user_id'] as int,
        fullName: map['full_name'] as String,
        displayName: map['display_name'] as String?,
        email: map['email'] as String,
      );

  /// Name for greetings: the display name if they set one, otherwise the
  /// first word of the full name ("Ruby Ahmed" -> "Ruby").
  String get firstName {
    final custom = displayName?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    final full = fullName.trim();
    return full.isEmpty ? '' : full.split(RegExp(r'\s+')).first;
  }

  /// First letter for the avatar circle ("R").
  String get initial {
    final name = firstName.isNotEmpty ? firstName : fullName.trim();
    return name.isEmpty ? '?' : name.characters.first.toUpperCase();
  }
}
