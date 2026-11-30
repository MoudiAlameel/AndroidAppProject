/// The date formats TAMAM stores in SQLite, in one place.
///
///   date      "yyyy-MM-dd"           e.g. 2026-11-26   (tasks.due_date)
///   time      "HH:mm"                e.g. 18:00        (tasks.due_time)
///   timestamp "yyyy-MM-dd HH:mm:ss"  e.g. 2026-11-26 16:40:00
///
/// Text in these formats sorts in time order, so SQL can compare and ORDER BY it.
/// The numbers are built by hand (not with the phone's locale), so they always use
/// Western digits, even on a phone set to Arabic.
///
/// Named DbDates (not DateUtils) because Flutter's material library already has a DateUtils class.
class DbDates {
  DbDates._();

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// 2026-11-30
  static String formatDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  /// 14:05
  static String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  /// 2026-11-30 14:05:09
  static String formatTimestamp(DateTime d) => '${formatDate(d)} ${formatTime(d)}:${_two(d.second)}';

  /// Today's date, "2026-11-30".
  static String today() => formatDate(DateTime.now());

  /// Current timestamp, "2026-11-30 14:05:09".
  static String now() => formatTimestamp(DateTime.now());

  /// Current time to the minute, "2026-11-30 14:05", used for overdue checks.
  static String nowMinutes() {
    final n = DateTime.now();
    return '${formatDate(n)} ${formatTime(n)}';
  }

  /// date plus (or minus) a number of days.
  static String plusDays(String date, int days) {
    final d = DateTime.parse(date);
    return formatDate(DateTime(d.year, d.month, d.day + days));
  }

  /// Monday of the week that contains date (the week strip runs M to S).
  static String startOfWeek(String date) {
    final d = DateTime.parse(date);
    return formatDate(DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday)));
  }

  /// A stored date (and optional time) as a DateTime, for date pickers and display formatting.
  static DateTime toDateTime(String date, [String? time]) {
    final d = DateTime.parse(date);
    if (time == null || time.isEmpty) {
      return d;
    }
    final parts = time.split(':');
    return DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
  }
}
