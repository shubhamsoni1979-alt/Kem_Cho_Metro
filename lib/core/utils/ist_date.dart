/// Dates in Ahmedabad (Asia/Kolkata, UTC+5:30, no daylight saving), so
/// streaks, quests and the daily question change at local midnight
/// wherever the phone's clock is set.
abstract final class IstDate {
  static const Duration _offset = Duration(hours: 5, minutes: 30);

  /// The Ahmedabad calendar day of [time], as a date-only value.
  static DateTime of(DateTime time) {
    final t = time.toUtc().add(_offset);
    return DateTime.utc(t.year, t.month, t.day);
  }

  /// 1 on 1 January.
  static int dayOfYear(DateTime time) {
    final d = of(time);
    return d.difference(DateTime.utc(d.year)).inDays + 1;
  }
}
