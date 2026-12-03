import 'package:flutter/material.dart';
import 'database/tamam_database.dart';
import 'app_state.dart';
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
import 'services/tamam_backend.dart';
import 'theme/tamam_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DemoAccount.ensureCreated();
  await SettingsService.loadTheme();
  runApp(const TamamApp());
}

class TamamApp extends StatelessWidget {
  const TamamApp({super.key});

  @override
  Widget build(BuildContext context) {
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
        },
        onGenerateRoute: (settings) {
          if (settings.name == Routes.listDetails &&
              settings.arguments is TaskList) {
            final list = settings.arguments! as TaskList;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => ListDetailsScreen(list: list),
            );
          }
          if (settings.name == Routes.addTask) {
            final list =
                settings.arguments is TaskList ? settings.arguments as TaskList : null;
            return MaterialPageRoute<bool>(
              settings: settings,
              builder: (_) => AddTaskScreen(initialList: list),
            );
          }
          return null;
        },
      ),
    );
  }
}
