import 'package:shared_preferences/shared_preferences.dart';

/// small stuff we keep in SharedPreferences instead of sqlite:
/// who's logged in, the light/dark/system theme, and first launch state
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

  // -- logged in user --

  Future<void> signIn(int userId) async {
    await _prefs.setInt(_keyUserId, userId);
  }

  /// id of the logged in user, or null if nobody is
  int? get userId => _prefs.getInt(_keyUserId);

  bool get isSignedIn => userId != null;

  /// sign out = forget who's logged in. their tasks stay in the db
  Future<void> signOut() async {
    await _prefs.remove(_keyUserId);
  }

  // -- theme (settings > appearance) --

  Future<void> setTheme(String theme) async {
    await _prefs.setString(_keyTheme, theme);
  }

  String get theme => _prefs.getString(_keyTheme) ?? themeSystem;

  // -- welcome screen --

  /// true until the welcome screen has been finished once on this phone
  bool get shouldShowWelcome => !(_prefs.getBool(_keyWelcomeDone) ?? false);

  /// saves the optional "what should we call you?" name and marks welcome as done
  Future<void> finishWelcome(String? name) async {
    await _prefs.setBool(_keyWelcomeDone, true);
    if (name == null || name.trim().isEmpty) {
      await _prefs.remove(_keyWelcomeName);
    } else {
      await _prefs.setString(_keyWelcomeName, name.trim());
    }
  }

  /// the name from the welcome screen (or null). pass it to registerUser as
  /// the display name
  String? get welcomeName => _prefs.getString(_keyWelcomeName);
}
