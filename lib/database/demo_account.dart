import 'database_helper.dart';
import 'sample_data.dart';

/// The built-in demo account (student@iau.edu / Tamam2026).
///
/// On the very first launch (no accounts yet) we create it and fill it with
/// tasks dated around that day. People who sign up later get their own empty
/// account; nobody can see anyone else's tasks.
///
/// To get fresh demo dates, clear the app data or reinstall.
class DemoAccount {
  DemoAccount._();

  static const String email = 'student@iau.edu'; // sign in ignores case
  static const String password = 'Tamam2026';

  /// Creates the demo account if there are no accounts yet.
  static Future<void> ensureCreated() async {
    final db = DatabaseHelper.instance;
    if (await db.countUsers() > 0) return;
    final userId =
        await db.registerUser('IAU Student', 'Student', email, password);
    if (userId != -1) await SampleData.load(userId);
  }
}
