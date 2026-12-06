/// All the date formats we save in SQLite, in one place.
///
///   date      "yyyy-MM-dd"           e.g. 2026-11-26   (tasks.due_date)
///   time      "HH:mm"                e.g. 18:00        (tasks.due_time)
///   timestamp "yyyy-MM-dd HH:mm:ss"  e.g. 2026-11-26 16:40:00
///
/// These sort in time order as plain text, so SQL can compare and ORDER BY
/// them. We build the strings by hand (instead of using the phone's locale)
/// so the digits are always 0-9, even if the phone is set to Arabic.
///
/// Called DbDates and not DateUtils because Flutter already has a DateUtils.
class DbDates {
  DbDates._();

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// "2026-11-30"
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  /// "14:05"
  static String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  /// "2026-11-30 14:05:09"
  static String formatTimestamp(DateTime d) =>
      '${formatDate(d)} ${formatTime(d)}:${_two(d.second)}';

  /// Today's date, "2026-11-30".
  static String today() => formatDate(DateTime.now());

  /// The current timestamp, "2026-11-30 14:05:09".
  static String now() => formatTimestamp(DateTime.now());

  /// The current time to the minute, "2026-11-30 14:05". Used for overdue checks.
  static String nowMinutes() {
    final n = DateTime.now();
    return '${formatDate(n)} ${formatTime(n)}';
  }

  /// The Monday of the week that [date] is in (the week strip goes Mon to Sun).
  static DateTime startOfWeek(DateTime date) {
    return DateTime(
        date.year, date.month, date.day - (date.weekday - DateTime.monday));
  }
}
