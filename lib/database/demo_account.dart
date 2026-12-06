import 'database_helper.dart';
import 'sample_data.dart';

/// the built in demo account.
///
/// on the very first launch (no accounts yet) we create this account and
/// fill it with tasks dated around that day. anyone who signs up after that
/// gets their own empty account, they can't see each other's stuff.
///
/// call it once in main() before runApp():
///
///   Future<void> main() async {
///     WidgetsFlutterBinding.ensureInitialized();
///     await DemoAccount.ensureCreated();
///     runApp(const TamamApp());
///   }
///
/// if you want fresh dates (like on demo day) clear the app data or reinstall
class DemoAccount {
  DemoAccount._();

  static const String email = 'student@iau.edu'; // sign in ignores case so Student@iau.edu works too
  static const String password = 'Tamam2026';
  static const String fullName = 'IAU Student';
  static const String displayName = 'Student';

  /// makes the demo account + tasks if there are no accounts yet.
  /// returns true if it made it now, false if accounts already existed
  static Future<bool> ensureCreated() async {
    final db = DatabaseHelper.instance;
    if (await db.countUsers() > 0) {
      return false;
    }
    final userId = await db.registerUser(fullName, displayName, email, password);
    if (userId == -1) {
      return false;
    }
    await SampleData.load(userId);
    return true;
  }
}
