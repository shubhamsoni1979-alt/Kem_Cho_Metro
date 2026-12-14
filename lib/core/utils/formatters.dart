import 'package:material_ui/material_ui.dart';

/// Clock time in the phone's 12 or 24-hour style, e.g. "8:14 AM" or "08:14".
String formatClock(BuildContext context, DateTime time) {
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(time),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

/// "now", "in 1 min", "in 12 min".
String formatMinutesAway(int minutes) =>
    minutes <= 0 ? 'now' : 'in $minutes min';

/// "1 rider", "3 riders".
String ridersLabel(int count) => count == 1 ? '1 rider' : '$count riders';

/// "44:59" for a countdown; hours are folded into minutes.
String formatCountdown(Duration remaining) {
  final d = remaining.isNegative ? Duration.zero : remaining;
  final minutes = d.inMinutes.toString().padLeft(2, '0');
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "12 Dec 2026".
String formatShortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// "1-day streak", "5-day streak".
String streakLabel(int days) => '$days-day streak';
