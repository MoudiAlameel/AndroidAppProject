import '../app_state.dart';
import '../database/database_helper.dart';
import '../database/demo_account.dart';
import '../database/session_manager.dart';
import '../routes.dart';
import 'list_service.dart';
import 'settings_service.dart';

class AuthResult {
  const AuthResult({required this.success, this.errorMessage});

  final bool success;
  final String? errorMessage;
}

class AuthService {
  AuthService._();

  // runs on splash to setup db/theme and see where to go next
  static Future<String> decideStartRoute() async {
    try {
      await DatabaseHelper.instance.database;
      await DemoAccount.ensureCreated();
      await SettingsService.loadTheme();

      final session = await SessionManager.create();
      if (session.shouldShowWelcome) return Routes.welcome;

      final savedUserId = session.userId;
      if (savedUserId != null) {
        final user = await DatabaseHelper.instance.getUser(savedUserId);
        if (user != null) {
          AppState.setSignedInUser(user);
          await ListService.loadLists();
          return Routes.home;
        }
        await session.signOut(); // old user id doesn't exist anymore
      }

      return Routes.signIn;
    } catch (_) {
      return Routes.welcome;
    }
  }

  static Future<void> finishWelcome(String name) async {
    try {
      final session = await SessionManager.create();
      await session.finishWelcome(name);
    } catch (_) {}
  }

  static Future<AuthResult> signIn(String email, String password) async {
    try {
      final user = await DatabaseHelper.instance.loginUser(email, password);
      if (user == null) {
        return const AuthResult(
          success: false,
          errorMessage: 'Email or password is incorrect.',
        );
      }

      final session = await SessionManager.create();
      await session.signIn(user.id);

      AppState.setSignedInUser(user);
      AppState.homeTab.value = 0;
      await ListService.loadLists();

      return const AuthResult(success: true);
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'Could not sign in. Please try again.',
      );
    }
  }

  static Future<AuthResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final session = await SessionManager.create();
      final db = DatabaseHelper.instance;

      final userId = await db.registerUser(
        fullName,
        session.welcomeName,
        email,
        password,
      );
      if (userId == -1) {
        return const AuthResult(
          success: false,
          errorMessage: 'An account with this email already exists.',
        );
      }

      final user = await db.getUser(userId);
      if (user == null) {
        return const AuthResult(
          success: false,
          errorMessage: 'Could not load your new account. Please sign in.',
        );
      }

      await session.signIn(userId);
      AppState.setSignedInUser(user);
      AppState.homeTab.value = 0;
      await ListService.loadLists();

      return const AuthResult(success: true);
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'Could not create the account. Please try again.',
      );
    }
  }

  static Future<bool> updateFullName(String newName) async {
    final cleanName = newName.trim();
    final current = AppState.user.value;
    final userId = AppState.currentUserId.value;
    final dbUser = AppState.dbUser.value;

    if (userId == null || dbUser == null) {
      AppState.user.value = current.copyWith(name: cleanName);
      return true;
    }

    final ok = await DatabaseHelper.instance.updateProfile(
      userId,
      cleanName,
      dbUser.displayName,
      dbUser.email,
    );
    if (!ok) return false;

    final updated = await DatabaseHelper.instance.getUser(userId);
    if (updated != null) {
      AppState.setSignedInUser(updated);
    } else {
      AppState.user.value = current.copyWith(name: cleanName);
    }
    return true;
  }

  static Future<AuthResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final userId = AppState.currentUserId.value;
    if (userId == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'No signed-in user found.',
      );
    }

    try {
      final ok = await DatabaseHelper.instance.changePassword(
        userId,
        currentPassword,
        newPassword,
      );
      if (!ok) {
        return const AuthResult(
          success: false,
          errorMessage: 'Current password is incorrect.',
        );
      }
      return const AuthResult(success: true);
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'Could not change the password. Try again.',
      );
    }
  }

  static Future<void> signOut() async {
    try {
      final session = await SessionManager.create();
      await session.signOut();
    } catch (_) {}
    AppState.clearUser();
  }

  static Future<bool> deleteAccount() async {
    final userId = AppState.currentUserId.value;
    if (userId != null) {
      await DatabaseHelper.instance.deleteAccount(userId);
    }
    await signOut();
    return true;
  }
}
