import 'package:shared_preferences/shared_preferences.dart';

/// Small settings kept in SharedPreferences (not in SQLite):
/// who is signed in, the Light / Dark / System theme, and first-launch state.
///
///   final session = await SessionManager.create();
///   if (session.isSignedIn) { ... }
class SessionManager {
  static const String _keyUserId = 'signed_in_user_id';
  static const String _keyTheme = 'theme';
  static const String _keyWelcomeDone = 'welcome_done';
  static const String _keyWelcomeName = 'welcome_name';

  static const String themeLight = 'light';
  static const String themeDark = 'dark';
  static const String themeSystem = 'system';

  final SharedPreferences _prefs;

  SessionManager._(this._prefs);

  static Future<SessionManager> create() async {
    return SessionManager._(await SharedPreferences.getInstance());
  }

  // ---------- Signed-in user ----------

  Future<void> signIn(int userId) async {
    await _prefs.setInt(_keyUserId, userId);
  }

  /// The signed-in user's id, or null if nobody is signed in.
  int? get userId => _prefs.getInt(_keyUserId);

  bool get isSignedIn => userId != null;

  /// Sign out: forgets who is signed in. The user's tasks stay in the database.
  Future<void> signOut() async {
    await _prefs.remove(_keyUserId);
  }

  // ---------- Theme (Settings > Appearance) ----------

  Future<void> setTheme(String theme) async {
    await _prefs.setString(_keyTheme, theme);
  }

  String get theme => _prefs.getString(_keyTheme) ?? themeSystem;

  // ---------- Welcome screen ----------

  /// True until the Welcome screen has been completed once on this device.
  bool get shouldShowWelcome => !(_prefs.getBool(_keyWelcomeDone) ?? false);

  /// Saves the optional "What should we call you?" name and marks Welcome as done.
  Future<void> finishWelcome(String? name) async {
    await _prefs.setBool(_keyWelcomeDone, true);
    if (name == null || name.trim().isEmpty) {
      await _prefs.remove(_keyWelcomeName);
    } else {
      await _prefs.setString(_keyWelcomeName, name.trim());
    }
  }

  /// The name typed on the Welcome screen, or null. Pass it to registerUser as the display name.
  String? get welcomeName => _prefs.getString(_keyWelcomeName);
}
