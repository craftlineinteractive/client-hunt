/// The calendar-day key the free search quota is counted against.
///
/// The key is the **local** date, not UTC: the allowance resets at the user's
/// midnight, and a traveller's new local day is a new allowance. `YYYY-MM-DD`
/// sorts lexicographically, which is what makes "is this a later day?" a string
/// comparison instead of date arithmetic.
class QuotaDay {
  const QuotaDay._();

  /// The local date of [time] as `YYYY-MM-DD`.
  static String of(DateTime time) {
    final String year = time.year.toString().padLeft(4, '0');
    final String month = time.month.toString().padLeft(2, '0');
    final String day = time.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// True when [a] is a later date than [b].
  static bool isAfter(String a, String b) => a.compareTo(b) > 0;

  /// True when [a] is an earlier date than [b].
  static bool isBefore(String a, String b) => a.compareTo(b) < 0;
}
