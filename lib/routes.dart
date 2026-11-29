/// Route names used by the screens. Register them in MaterialApp.routes
/// (see main.dart).
class Routes {
  Routes._();

  // Screens in this folder.
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String forgotPassword = '/forgot-password';
  static const String account = '/account';

  /// The main screen with the bottom bar (Today, Lists, Insights, Settings).
  static const String home = '/home';

  // Screens built by other teammates. These screens navigate to them, and
  // main.dart shows a placeholder until they are added.
  static const String listDetails = '/list';
  static const String completedTasks = '/completed';
  static const String exportReport = '/export';
  static const String addTask = '/add-task';
}
