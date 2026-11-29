import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamam/app_state.dart';
import 'package:tamam/main.dart';
import 'package:tamam/routes.dart';
import 'package:tamam/screens/account_screen.dart';
import 'package:tamam/screens/empty_list_screen.dart';
import 'package:tamam/screens/forgot_password_screen.dart';
import 'package:tamam/screens/lists_screen.dart';
import 'package:tamam/screens/settings_screen.dart';
import 'package:tamam/screens/sign_in_screen.dart';
import 'package:tamam/screens/sign_up_screen.dart';
import 'package:tamam/screens/welcome_screen.dart';
import 'package:tamam/theme/tamam_theme.dart';
import 'package:tamam/utils/validators.dart';

/// Wraps a screen in a MaterialApp with the TAMAM theme and simple routes.
Widget wrap(Widget screen, {ThemeMode mode = ThemeMode.light}) {
  return MaterialApp(
    theme: TamamTheme.light,
    darkTheme: TamamTheme.dark,
    themeMode: mode,
    home: screen,
    routes: {
      Routes.signIn: (_) => const Scaffold(body: Text('SIGN IN PAGE')),
      Routes.signUp: (_) => const Scaffold(body: Text('SIGN UP PAGE')),
      Routes.home: (_) => const Scaffold(body: Text('HOME PAGE')),
      Routes.forgotPassword: (_) => const Scaffold(body: Text('FORGOT PAGE')),
      Routes.account: (_) => const Scaffold(body: Text('ACCOUNT PAGE')),
      Routes.listDetails: (_) => const Scaffold(body: Text('LIST PAGE')),
      Routes.completedTasks: (_) => const Scaffold(body: Text('DONE PAGE')),
      Routes.exportReport: (_) => const Scaffold(body: Text('EXPORT PAGE')),
      Routes.addTask: (_) => const Scaffold(body: Text('ADD TASK PAGE')),
    },
  );
}

void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(await reveal(tester, text));
  await tester.pumpAndSettle();
}

Future<void> longPressText(WidgetTester tester, String text) async {
  await tester.longPress(await reveal(tester, text));
  await tester.pumpAndSettle();
}

/// Scrolls until [text] is on screen and returns its finder.
Future<Finder> reveal(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    // The item may be outside a lazy list: scroll down, then up, to it.
    final scrollable = find.byType(Scrollable).first;
    try {
      await tester.dragUntilVisible(
        find.text(text),
        scrollable,
        const Offset(0, -300),
        maxIteration: 10,
      );
    } on StateError {
      await tester.dragUntilVisible(
        find.text(text),
        scrollable,
        const Offset(0, 300),
        maxIteration: 20,
      );
    }
  }
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  return finder;
}

void main() {
  setUp(() {
    AppState.themeMode.value = ThemeMode.system;
    AppState.homeTab.value = 0;
    AppState.user.value = const AppUser(
      name: 'Ruby Ahmed',
      email: 'ruby@student.edu',
    );
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('ruby'), isNotNull);
      expect(Validators.email('ruby@student'), isNotNull);
      expect(Validators.email('ruby@student.edu'), isNull);
      expect(Validators.email('  ruby.a+1@mail.iau.edu.sa '), isNull);
    });

    test('new password and confirm', () {
      expect(Validators.newPassword('abc1'), isNotNull);
      expect(Validators.newPassword('abcdefgh'), isNotNull);
      expect(Validators.newPassword('abcdefg1'), isNull);
      expect(Validators.confirmPassword('x', 'y'), 'Passwords do not match');
      expect(Validators.confirmPassword('abcdefg1', 'abcdefg1'), isNull);
    });

    test('names', () {
      expect(Validators.optionalName(''), isNull);
      expect(Validators.optionalName('a' * 31), isNotNull);
      expect(Validators.fullName(' '), isNotNull);
      expect(Validators.fullName('Ruby Ahmed'), isNull);
    });

    test('password strength', () {
      expect(PasswordStrength.of(''), PasswordStrength.none);
      expect(PasswordStrength.of('Ab1!'), PasswordStrength.weak);
      expect(PasswordStrength.of('abcdefgh'), PasswordStrength.weak);
      expect(PasswordStrength.of('abcdefg1'), PasswordStrength.fair);
      expect(PasswordStrength.of('Abcdefg1'), PasswordStrength.strong);
      expect(PasswordStrength.of('Abcdef1!'), PasswordStrength.veryStrong);
    });
  });

  testWidgets('Splash opens Welcome on first launch', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const TamamApp());
    expect(find.text('TAMAM'), findsOneWidget);
    expect(find.text('Loading your tasks...'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('What should we call you?'), findsOneWidget);
  });

  testWidgets('Welcome validates name and goes to Sign in', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const WelcomeScreen()));
    await tester.enterText(find.byType(TextFormField), 'a' * 31);
    await tapText(tester, 'Let’s plan');
    expect(find.text('Please use 30 characters or fewer'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Ruby');
    await tapText(tester, 'Let’s plan');
    expect(find.text('SIGN IN PAGE'), findsOneWidget);
  });

  testWidgets('Sign in shows errors, then signs in', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const SignInScreen()));
    await tapText(tester, 'Sign in');
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'ruby@');
    await tester.pump();
    expect(find.text('Please enter a valid email'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'ruby@student.edu',
    );
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tapText(tester, 'Sign in');
    expect(find.text('HOME PAGE'), findsOneWidget);
  });

  testWidgets('Sign in links and password eye', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const SignInScreen()));
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tapText(tester, 'Forgot password?');
    expect(find.text('FORGOT PAGE'), findsOneWidget);
  });

  testWidgets('Sign up validates every field and the terms', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const SignUpScreen()));
    await tapText(tester, 'Create account');
    expect(find.text('Please enter your name'), findsOneWidget);
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter a password'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
    expect(find.text('Please accept the terms to continue'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ruby Ahmed');
    await tester.enterText(fields.at(1), 'ruby@student.edu');
    await tester.enterText(fields.at(2), 'Abcdefg1');
    await tester.pump();
    expect(
      find.text('Strong password · at least 8 characters'),
      findsOneWidget,
    );
    await tester.enterText(fields.at(3), 'Abcdefg2');
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);

    await tester.enterText(fields.at(3), 'Abcdefg1');
    await tester.pump();
    expect(find.text('Passwords do not match'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tapText(tester, 'I agree to the Terms of Use and Privacy Policy.');
    expect(find.text('Please accept the terms to continue'), findsNothing);
    await tapText(tester, 'Create account');
    expect(find.text('HOME PAGE'), findsOneWidget);
  });

  testWidgets('Forgot password sends the link', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const ForgotPasswordScreen()));
    await tapText(tester, 'Send reset link');
    expect(find.text('Please enter your email'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ruby@student.edu');
    await tapText(tester, 'Send reset link');
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('ruby@student.edu. It expires'), findsOneWidget);
    expect(find.text('Send again'), findsOneWidget);
  });

  testWidgets('Account: edit profile and sign out dialog', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const AccountScreen()));
    expect(find.text('Ruby Ahmed'), findsOneWidget);
    expect(find.text('Synced · 2 min ago'), findsOneWidget);

    await tapText(tester, 'Edit profile');
    await tester.enterText(find.byType(TextFormField), ' ');
    await tapText(tester, 'Save');
    expect(find.text('Please enter your name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Ruby Ali');
    await tapText(tester, 'Save');
    expect(find.text('Ruby Ali'), findsOneWidget);
    expect(AppState.user.value.name, 'Ruby Ali');

    await tapText(tester, 'Change password');
    await tapText(tester, 'Save');
    expect(find.text('Please enter your password'), findsOneWidget);
    await tapText(tester, 'Cancel');

    await tapText(tester, 'Sign out');
    expect(find.text('Sign out?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Sign out?'), findsNothing);

    await tapText(tester, 'Sign out');
    await tapText(tester, 'Sign out');
    expect(find.text('SIGN IN PAGE'), findsOneWidget);
  });

  testWidgets('Settings switches theme and opens Account', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const SettingsScreen()));
    expect(find.text('Ruby'), findsOneWidget);
    await tapText(tester, 'Dark');
    expect(AppState.themeMode.value, ThemeMode.dark);
    await tapText(tester, 'Light');
    expect(AppState.themeMode.value, ThemeMode.light);

    await tapText(tester, 'Delete completed tasks');
    expect(find.text('Delete completed tasks?'), findsOneWidget);
    await tapText(tester, 'Cancel');

    await tapText(tester, 'Personalize your planner');
    expect(find.text('ACCOUNT PAGE'), findsOneWidget);
  });

  testWidgets('Settings renders in dark mode', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const SettingsScreen(), mode: ThemeMode.dark));
    expect(find.text('Appearance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lists: create, duplicate name, options', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const ListsScreen()));
    expect(find.text('Your lists'), findsOneWidget);
    expect(find.text('17 active'), findsOneWidget);

    // Empty name is blocked.
    await tapText(tester, 'New list');
    await tapText(tester, 'Create list');
    expect(find.text('Please enter a list name'), findsOneWidget);

    // Duplicate name is blocked (case-insensitive).
    await tester.enterText(find.byType(TextFormField), 'university');
    await tester.pump();
    expect(find.text('You already have a list with this name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Graduation project');
    await tester.pump();
    expect(find.text('18/30'), findsOneWidget);
    await tapText(tester, 'Create list');
    expect(find.text('Graduation project'), findsOneWidget);

    // Inbox cannot be renamed or deleted.
    await longPressText(tester, 'Inbox');
    expect(find.text('Rename list'), findsNothing);
    expect(find.text('Delete list'), findsNothing);
    await tapText(tester, 'Close');

    // Delete Shopping: its 2 active tasks move to Inbox (3 -> 5).
    await longPressText(tester, 'Shopping');
    await tapText(tester, 'Delete list');
    expect(find.text('Delete "Shopping"?'), findsOneWidget);
    await tapText(tester, 'Delete');
    expect(find.text('Shopping'), findsNothing);
    expect(find.text('5 active'), findsOneWidget);
    expect(find.text('17 active'), findsOneWidget);

    // Rename Personal.
    await longPressText(tester, 'Personal');
    await tapText(tester, 'Rename list');
    expect(find.text('Rename list'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Home');
    await tapText(tester, 'Save');
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Personal'), findsNothing);

    await tapText(tester, 'University');
    expect(find.text('LIST PAGE'), findsOneWidget);
  });

  testWidgets('Empty list state and tabs', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      wrap(
        const EmptyListScreen(
          list: TaskList(
            id: 'g',
            name: 'Graduation project',
            color: Color(0xFF1D7A64),
          ),
        ),
      ),
    );
    expect(find.text('Graduation project'), findsOneWidget);
    expect(find.text('0 active · 0 completed'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);

    await tapText(tester, 'Completed');
    expect(find.text('No completed tasks yet'), findsOneWidget);
    expect(find.text('Add task'), findsNothing);

    await tapText(tester, 'All');
    await tapText(tester, 'Add task');
    expect(find.text('ADD TASK PAGE'), findsOneWidget);
  });

  testWidgets('Full app: home tabs and Account from Settings', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const TamamApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Welcome -> Sign in -> Home.
    await tapText(tester, 'Let’s plan');
    await tester.enterText(
      find.byType(TextFormField).first,
      'ruby@student.edu',
    );
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tapText(tester, 'Sign in');
    expect(find.text('Today screen goes here'), findsOneWidget);

    await tapText(tester, 'Lists');
    expect(find.text('Your lists'), findsOneWidget);

    // Open a list, then use the bottom bar to jump to Settings.
    await tapText(tester, 'University');
    expect(find.text('Nothing here yet'), findsOneWidget);
    await tapText(tester, 'Settings');
    expect(find.text('Appearance'), findsOneWidget);

    await tapText(tester, 'Personalize your planner');
    expect(find.text('Account'), findsOneWidget);
    await tapText(tester, 'Sign out');
    await tapText(tester, 'Sign out');
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
