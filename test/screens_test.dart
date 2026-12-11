import 'dart:ffi' show DynamicLibrary;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite3/open.dart';
import 'package:tamam/app_state.dart';
import 'package:tamam/database/database_helper.dart';
import 'package:tamam/database/demo_account.dart';
import 'package:tamam/main.dart';
import 'package:tamam/models/subtask.dart';
import 'package:tamam/models/task.dart';
import 'package:tamam/models/user.dart';
import 'package:tamam/routes.dart';
import 'package:tamam/screens/account_screen.dart';
import 'package:tamam/screens/add_task_screen.dart';
import 'package:tamam/screens/list_details_screen.dart';
import 'package:tamam/screens/lists_screen.dart';
import 'package:tamam/screens/location_picker_screen.dart';
import 'package:tamam/screens/map_screen.dart';
import 'package:tamam/screens/settings_screen.dart';
import 'package:tamam/screens/sign_in_screen.dart';
import 'package:tamam/screens/sign_up_screen.dart';
import 'package:tamam/screens/task_details_screen.dart';
import 'package:tamam/screens/welcome_screen.dart';
import 'package:tamam/services/auth_service.dart';
import 'package:tamam/services/list_service.dart';
import 'package:tamam/services/task_service.dart';
import 'package:tamam/theme/tamam_theme.dart';
import 'package:tamam/utils/validators.dart';
import 'package:tamam/widgets/tamam_map.dart';

/// puts a screen in a MaterialApp with our theme and some simple routes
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

Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );
}

Future<void> waitForWelcome(WidgetTester tester) async {
  final heading = find.text('What should we call you?');
  final deadline = DateTime.now().add(const Duration(seconds: 20));
  while (heading.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(heading, findsOneWidget);
  await settle(tester);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(await reveal(tester, text));
  await settle(tester);
}

Future<void> longPressText(WidgetTester tester, String text) async {
  await tester.longPress(await reveal(tester, text));
  await settle(tester);
}

/// scrolls until [text] is on screen and returns the finder
Future<Finder> reveal(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    // it might be off screen in a lazy list so scroll down then up to find it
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
  await settle(tester);
  return finder;
}

Future<int> seedStudent() async {
  final id = await DatabaseHelper.instance.registerUser(
    'Ruby Ahmed',
    'Ruby',
    'ruby@student.edu',
    'secret123',
  );
  expect(id, greaterThan(0));
  return id;
}

/// creates Ruby's account and signs in as her
Future<void> signInAsStudent() async {
  await seedStudent();
  expect(await AuthService.signIn('ruby@student.edu', 'secret123'), isNull);
}

void initializeTestSqlite() {
  sqfliteFfiInit();
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
}

void main() {
  // widget actions + sqlite run in real time here, including password
  // hashing in its own isolate
  LiveTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
  databaseFactory = createDatabaseFactoryFfi(ffiInit: initializeTestSqlite);
  late Directory databaseDirectory;

  setUp(() async {
    databaseDirectory = await Directory.systemTemp.createTemp('tamam-test-');
    await databaseFactory.setDatabasesPath(databaseDirectory.path);
    SharedPreferences.setMockInitialValues({});
    AppState.clear();
    AppState.themeMode.value = ThemeMode.system;
    // no network map tiles in tests (the pins and lists still draw)
    TamamMap.showTiles = false;
  });

  tearDown(() async {
    await DatabaseHelper.instance.close();
    await databaseDirectory.delete(recursive: true);
  });

  test('Task completion and subtasks survive reopening SQLite', () async {
    final db = DatabaseHelper.instance;
    final userId = await seedStudent();
    final inboxId = await db.getInboxId(userId);
    final taskId = await db.addTask(
      Task(listId: inboxId, title: 'Prepare presentation'),
      [Subtask(title: 'Rehearse demo')],
    );
    expect(taskId, greaterThan(0));
    expect(await db.setTaskCompleted(taskId, completeSubtasks: true), isTrue);

    await db.close();

    expect((await db.getTask(taskId))?.isCompleted, isTrue);
    final subtask = (await db.getSubtasks(taskId)).single;
    expect(subtask.title, 'Rehearse demo');
    expect(subtask.isDone, isTrue);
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
    await waitForWelcome(tester);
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
    await seedStudent();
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

    // we removed forgot password and google sign in
    expect(find.text('Forgot password?'), findsNothing);
    expect(find.text('Continue with Google'), findsNothing);

    await tapText(tester, 'Sign up');
    expect(find.text('SIGN UP PAGE'), findsOneWidget);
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

  testWidgets('Account: edit profile and sign out dialog', (tester) async {
    await signInAsStudent();
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const AccountScreen()));
    expect(find.text('Ruby Ahmed'), findsOneWidget);
    expect(find.text('Saved on this device'), findsOneWidget);

    await tapText(tester, 'Edit profile');
    await tester.enterText(find.byType(TextFormField), ' ');
    await tapText(tester, 'Save');
    expect(find.text('Please enter your name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Ruby Ali');
    await tapText(tester, 'Save');
    expect(find.text('Ruby Ali'), findsOneWidget);
    expect(AppState.currentUser.value?.fullName, 'Ruby Ali');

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
    AppState.currentUser.value = const User(
      id: 1,
      fullName: 'Ruby Ahmed',
      displayName: 'Ruby',
      email: 'ruby@student.edu',
    );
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
    // the demo account has 17 active tasks: University 8, Personal 4,
    // Shopping 3, Inbox 2
    await DemoAccount.ensureCreated();
    expect(
      await AuthService.signIn(DemoAccount.email, DemoAccount.password),
      isNull,
    );
    usePhoneSize(tester);
    await tester.pumpWidget(wrap(const ListsScreen()));
    expect(find.text('Your lists'), findsOneWidget);
    expect(find.text('17 active'), findsOneWidget);

    // empty name gets blocked
    await tapText(tester, 'New list');
    await tapText(tester, 'Create list');
    expect(find.text('Please enter a list name'), findsOneWidget);

    // duplicate name gets blocked (ignores case)
    await tester.enterText(find.byType(TextFormField), 'university');
    await tester.pump();
    expect(find.text('You already have a list with this name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Graduation project');
    await tester.pump();
    expect(find.text('18/30'), findsOneWidget);
    await tapText(tester, 'Create list');
    expect(find.text('Graduation project'), findsOneWidget);

    // can't rename or delete inbox
    await longPressText(tester, 'Inbox');
    expect(find.text('Rename list'), findsNothing);
    expect(find.text('Delete list'), findsNothing);
    await tapText(tester, 'Close');

    // delete shopping: its 3 active tasks move to inbox (2 -> 5)
    await longPressText(tester, 'Shopping');
    await tapText(tester, 'Delete list');
    expect(find.text('Delete "Shopping"?'), findsOneWidget);
    await tapText(tester, 'Delete');
    expect(find.text('Shopping'), findsNothing);
    expect(find.text('5 active'), findsOneWidget);
    expect(await reveal(tester, '17 active'), findsOneWidget);

    // rename personal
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
    await signInAsStudent();
    await ListService.createList('Graduation project', const Color(0xFF1D7A64));
    final list = AppState.lists.value.firstWhere(
      (l) => l.name == 'Graduation project',
    );

    usePhoneSize(tester);
    await tester.pumpWidget(wrap(ListDetailsScreen(list: list)));
    await settle(tester);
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

  group('Map', () {
    test('a task keeps its place, and loses it when removed', () async {
      final db = DatabaseHelper.instance;
      final userId = await seedStudent();
      final inboxId = await db.getInboxId(userId);
      final task = Task(
        listId: inboxId,
        title: 'Return library book',
        locationName: 'Library',
        latitude: 26.3911,
        longitude: 50.1929,
      );
      final taskId = await db.addTask(task, []);
      expect(taskId, greaterThan(0));
      await db.addTask(Task(listId: inboxId, title: 'No place'), []);

      await db.close(); // still there after reopening SQLite
      var saved = (await db.getTask(taskId))!;
      expect(saved.hasLocation, isTrue);
      expect(saved.locationLabel, 'Library');
      expect(saved.latitude, closeTo(26.3911, 1e-9));
      expect(saved.longitude, closeTo(50.1929, 1e-9));

      final onMap = await db.getTasksWithLocation(userId);
      expect(onMap.map((t) => t.title), ['Return library book']);

      // finished tasks only show with "Show completed"
      await db.setTaskCompleted(taskId);
      expect(await db.getTasksWithLocation(userId), isEmpty);
      expect(
        await db.getTasksWithLocation(userId, includeCompleted: true),
        hasLength(1),
      );

      // a name without coordinates is not saved
      saved
        ..latitude = null
        ..longitude = null;
      expect(await db.updateTask(saved, null), isTrue);
      saved = (await db.getTask(taskId))!;
      expect(saved.hasLocation, isFalse);
      expect(saved.locationName, isNull);
    });

    test('an old version 1 database gets the place columns', () async {
      final path = p.join(await getDatabasesPath(), 'tamam.db');
      final old = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute(
            'CREATE TABLE tasks (task_id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'list_id INTEGER NOT NULL, title TEXT NOT NULL)',
          ),
        ),
      );
      await old.insert('tasks', {'list_id': 1, 'title': 'Old task'});
      await old.close();

      final db = await DatabaseHelper.instance.database;
      expect(await db.getVersion(), 2);
      final rows = await db.query('tasks');
      expect(rows.single['title'], 'Old task');
      expect(rows.single.containsKey('latitude'), isTrue);
      expect(rows.single['latitude'], isNull);
    });

    testWidgets('pick a place for a new task, then see it on the map', (
      tester,
    ) async {
      await signInAsStudent();
      usePhoneSize(tester);
      // the form pops itself after saving, so open it from a start page
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddTaskScreen()),
                ),
                child: const Text('OPEN FORM'),
              ),
            ),
          ),
        ),
      );
      await tapText(tester, 'OPEN FORM');

      await tester.enterText(find.byType(TextFormField).first, 'Study group');
      await tapText(tester, 'Add location');
      expect(find.byType(LocationPickerScreen), findsOneWidget);

      // saving without a pin asks for one
      await tapText(tester, 'Save location');
      expect(find.text('Tap the map to drop a pin first.'), findsOneWidget);

      // a quick place drops the pin and fills in the name
      await tapText(tester, 'Library');
      expect(find.byKey(const ValueKey('picked-pin')), findsOneWidget);
      await tapText(tester, 'Save location');
      expect(find.byType(LocationPickerScreen), findsNothing);
      expect(find.text('Library'), findsOneWidget);

      await tapText(tester, 'Save task');
      final onMap = await TaskService.getTasksWithLocation();
      expect(onMap.single.title, 'Study group');
      expect(onMap.single.locationName, 'Library');

      // the Map tab lists it with its pin
      await tester.pumpWidget(
        KeyedSubtree(key: UniqueKey(), child: wrap(const MapScreen())),
      );
      await settle(tester);
      expect(find.text('1 task with a place'), findsOneWidget);
      expect(find.text('Study group'), findsOneWidget);
      expect(find.byKey(ValueKey('pin-${onMap.single.id}')), findsOneWidget);

      // and Task details shows the place
      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: wrap(TaskDetailsScreen(taskId: onMap.single.id)),
        ),
      );
      await settle(tester);
      await reveal(tester, 'Location');
      expect(find.text('Library'), findsOneWidget);
    });

    testWidgets('Map tab with no places', (tester) async {
      await signInAsStudent();
      usePhoneSize(tester);
      await tester.pumpWidget(wrap(const MapScreen()));
      await settle(tester);
      expect(find.text('No places yet'), findsOneWidget);
      expect(find.text('0 tasks with a place'), findsOneWidget);
    });
  });

  testWidgets('Full app: home tabs and Account from Settings', (tester) async {
    await seedStudent();
    usePhoneSize(tester);
    await tester.pumpWidget(const TamamApp());
    await waitForWelcome(tester);

    // welcome -> sign in -> home
    await tapText(tester, 'Let’s plan');
    await tester.enterText(
      find.byType(TextFormField).first,
      'ruby@student.edu',
    );
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tapText(tester, 'Sign in');
    expect(find.text('Day progress'), findsOneWidget);

    await tapText(tester, 'Lists');
    expect(find.text('Your lists'), findsOneWidget);

    await tapText(tester, 'Map');
    expect(find.text('Task map'), findsOneWidget);
    await tapText(tester, 'Lists');

    // open a list then use the bottom bar to go to settings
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
