import '../app_state.dart';
import '../database/database_helper.dart';
import '../database/demo_account.dart';
import '../database/session_manager.dart';
import '../models/user.dart';
import '../routes.dart';
import 'list_service.dart';
import 'settings_service.dart';

/// Sign in, sign up, sign out and account changes.
///
/// Methods that can fail return an error message to show the user, or null
/// when everything worked:
///
///   final error = await AuthService.signIn(email, password);
///   if (error == null) { /* go home */ } else { /* show error */ }
class AuthService {
  AuthService._();

  static DatabaseHelper get _db => DatabaseHelper.instance;

  /// Runs on the splash screen: sets up the database and theme, then decides
  /// where to go (welcome on first launch, home if still signed in, else sign in).
  static Future<String> decideStartRoute() async {
    try {
      await DemoAccount.ensureCreated();
      await SettingsService.loadTheme();

      if (!await SessionManager.welcomeDone()) return Routes.welcome;

      final savedUserId = await SessionManager.savedUserId();
      if (savedUserId != null) {
        final user = await _db.getUser(savedUserId);
        if (user != null) {
          await _startSession(user);
          return Routes.home;
        }
        await SessionManager.clearUserId(); // that account was deleted
      }
      return Routes.signIn;
    } catch (_) {
      return Routes.welcome;
    }
  }

  static Future<void> finishWelcome(String name) async {
    try {
      await SessionManager.finishWelcome(name);
    } catch (_) {
      // not saving the name is fine, the user can still sign in
    }
  }

  static Future<String?> signIn(String email, String password) async {
    try {
      final user = await _db.loginUser(email, password);
      if (user == null) return 'Email or password is incorrect.';
      await _startSession(user);
      return null;
    } catch (_) {
      return 'Could not sign in. Please try again.';
    }
  }

  static Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final displayName = await SessionManager.welcomeName();
      final userId =
          await _db.registerUser(fullName, displayName, email, password);
      if (userId == -1) return 'An account with this email already exists.';

      final user = await _db.getUser(userId);
      if (user == null)
        return 'Could not load your new account. Please sign in.';
      await _startSession(user);
      return null;
    } catch (_) {
      return 'Could not create the account. Please try again.';
    }
  }

  /// Returns false if saving failed.
  static Future<bool> updateFullName(String newName) async {
    final user = AppState.currentUser.value;
    if (user == null) return false;
    final ok =
        await _db.updateProfile(user.id, newName, user.displayName, user.email);
    if (ok) AppState.currentUser.value = await _db.getUser(user.id);
    return ok;
  }

  static Future<String?> changePassword(
      String currentPassword, String newPassword) async {
    final userId = AppState.userId;
    if (userId == null) return 'No signed-in user found.';
    try {
      final ok = await _db.changePassword(userId, currentPassword, newPassword);
      return ok ? null : 'Current password is incorrect.';
    } catch (_) {
      return 'Could not change the password. Try again.';
    }
  }

  static Future<void> signOut() async {
    try {
      await SessionManager.clearUserId();
    } catch (_) {
      // still clear the in-memory user below
    }
    AppState.clear();
  }

  static Future<void> deleteAccount() async {
    final userId = AppState.userId;
    if (userId != null) await _db.deleteAccount(userId);
    await signOut();
  }

  /// Remembers the user (so the app stays signed in after a restart) and
  /// loads their lists.
  static Future<void> _startSession(User user) async {
    await SessionManager.saveUserId(user.id);
    AppState.currentUser.value = user;
    AppState.homeTab.value = 0;
    await ListService.loadLists();
  }
}
