import 'database_helper.dart';
import 'sample_data.dart';

/// The built-in demo account.
///
/// On the very first launch (no accounts in the database yet) the app creates this account
/// and fills it with realistic tasks dated around that day. Anyone who signs up afterwards
/// gets their own, empty account next to it; the two never see each other's data.
///
/// Call it once in main(), before runApp():
///
///   Future<void> main() async {
///     WidgetsFlutterBinding.ensureInitialized();
///     await DemoAccount.ensureCreated();
///     runApp(const TamamApp());
///   }
///
/// To get fresh dates (for example on demo day), clear the app's data or reinstall it.
class DemoAccount {
  DemoAccount._();

  static const String email = 'student@iau.edu'; // sign-in is not case sensitive: Student@iau.edu works too
  static const String password = 'Tamam2026';
  static const String fullName = 'IAU Student';
  static const String displayName = 'Student';

  /// Creates the demo account and its tasks if the database has no accounts yet.
  /// Returns true if it was created now, false if accounts already existed.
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
