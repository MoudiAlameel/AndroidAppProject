import 'package:flutter/material.dart';

import 'app_state.dart';
import 'routes.dart';
import 'screens/account_screen.dart';
import 'screens/empty_list_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_shell.dart';
import 'screens/sign_in_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/tamam_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO(coding team): start Firebase before runApp:
  //   await Firebase.initializeApp(
  //     options: DefaultFirebaseOptions.currentPlatform,
  //   );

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
          Routes.forgotPassword: (_) => const ForgotPasswordScreen(),
          Routes.home: (_) => const HomeShell(),
          Routes.account: (_) => const AccountScreen(),

          // Placeholders for teammates' screens. Replace them when ready.
          Routes.completedTasks: (_) =>
              const PlaceholderScreen(title: 'Completed tasks'),
          Routes.exportReport: (_) =>
              const PlaceholderScreen(title: 'Export report'),
          Routes.addTask: (_) => const PlaceholderScreen(title: 'Add task'),
        },
        onGenerateRoute: (settings) {
          // List details needs the list as an argument.
          if (settings.name == Routes.listDetails &&
              settings.arguments is TaskList) {
            final list = settings.arguments! as TaskList;
            // TODO(coding team): show ListDetailsScreen (screen 10) when the
            // list has tasks, and EmptyListScreen only when it is empty.
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => EmptyListScreen(list: list),
            );
          }
          return null;
        },
      ),
    );
  }
}
