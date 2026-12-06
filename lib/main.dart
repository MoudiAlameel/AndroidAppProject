import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models/task_list.dart';
import 'routes.dart';
import 'screens/account_screen.dart';
import 'screens/add_task_screen.dart';
import 'screens/completed_tasks_screen.dart';
import 'screens/export_report_screen.dart';
import 'screens/home_shell.dart';
import 'screens/list_details_screen.dart';
import 'screens/search_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/settings_service.dart';
import 'theme/tamam_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // load the saved theme before the first frame so the colors don't flash
  await SettingsService.loadTheme();
  runApp(const TamamApp());
}

class TamamApp extends StatelessWidget {
  const TamamApp({super.key});

  @override
  Widget build(BuildContext context) {
    // rebuild the whole app when the theme changes in Settings
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppState.themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'TAMAM',
        debugShowCheckedModeBanner: false,
        theme: TamamTheme.light,
        darkTheme: TamamTheme.dark,
        themeMode: mode,
        initialRoute: Routes.splash,
        routes: {
          Routes.splash: (_) => const SplashScreen(),
          Routes.welcome: (_) => const WelcomeScreen(),
          Routes.signIn: (_) => const SignInScreen(),
          Routes.signUp: (_) => const SignUpScreen(),
          Routes.home: (_) => const HomeShell(),
          Routes.account: (_) => const AccountScreen(),
          Routes.completedTasks: (_) => const CompletedTasksScreen(),
          Routes.exportReport: (_) => const ExportReportScreen(),
          Routes.search: (_) => const SearchScreen(),
          // these two read an optional TaskList passed as `arguments`
          Routes.listDetails: (context) =>
              ListDetailsScreen(list: _listArgument(context)),
          Routes.addTask: (context) =>
              AddTaskScreen(initialList: _listArgument(context)),
        },
      ),
    );
  }

  static TaskList? _listArgument(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments;
    return argument is TaskList ? argument : null;
  }
}
