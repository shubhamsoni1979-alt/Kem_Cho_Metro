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
