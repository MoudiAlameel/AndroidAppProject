/// all the route names. they get registered in MaterialApp.routes (main.dart)
class Routes {
  Routes._();

  // screens in this folder
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String account = '/account';

  /// main screen with the bottom bar (today, lists, insights, settings)
  static const String home = '/home';

  // screens the other teammates are making. our screens navigate to these
  // and main.dart shows a placeholder until they're done
  static const String listDetails = '/list';
  static const String completedTasks = '/completed';
  static const String exportReport = '/export';
  static const String addTask = '/add-task';
  static const String search = '/search';
}
