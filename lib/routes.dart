/// Names for every screen you can navigate to with
/// `Navigator.of(context).pushNamed(Routes.xxx)`.
/// They are connected to their screens in main.dart.
class Routes {
  Routes._();

  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';

  /// The main screen with the bottom bar (Today, Lists, Insights, Settings).
  static const String home = '/home';

  static const String account = '/account';
  static const String completedTasks = '/completed';
  static const String exportReport = '/export';
  static const String search = '/search';

  /// Pass the TaskList as `arguments`, or nothing for "All tasks".
  static const String listDetails = '/list';

  /// Optionally pass a TaskList as `arguments` to pre-select that list.
  static const String addTask = '/add-task';
}
