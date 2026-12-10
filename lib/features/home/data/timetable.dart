import 'package:flutter/foundation.dart';

import 'station.dart';

/// One upcoming train at a station.
@immutable
class NextTrain {
  const NextTrain({
    required this.time,
    required this.minutesAway,
    required this.towards,
  });

  final DateTime time;
  final int minutesAway;

  /// The terminal the train is heading to.
  final String towards;

  @override
  bool operator ==(Object other) =>
      other is NextTrain &&
      other.time == time &&
      other.minutesAway == minutesAway &&
      other.towards == towards;

  @override
  int get hashCode => Object.hash(time, minutesAway, towards);
}

/// Either the next trains, or (outside service hours) when service resumes.
@immutable
class NextTrains {
  const NextTrains({required this.trains, this.resumesAt});

  final List<NextTrain> trains;
  final DateTime? resumesAt;

  @override
  bool operator ==(Object other) =>
      other is NextTrains &&
      other.resumesAt == resumesAt &&
      listEquals(other.trains, trains);

  @override
  int get hashCode => Object.hash(Object.hashAll(trains), resumesAt);
}

/// The line's timetable. Trains leave each end every [headwayMin] minutes
/// from [firstTrainMin] to [lastTrainMin] (minutes after midnight) and take
/// [runMinutes] between neighbouring stations.
@immutable
class Timetable {
  const Timetable({
    required this.line,
    required this.firstTrainMin,
    required this.lastTrainMin,
    required this.headwayMin,
    required this.runMinutes,
    required this.stations,
  });

  factory Timetable.fromMap(Map<String, dynamic> map) {
    final stations = (map['stations'] as List<dynamic>)
        .map((s) => Station.fromMap(s as Map<String, dynamic>))
        .toList(growable: false);
    final headway = map['headwayMin'] as int;
    if (headway <= 0 || stations.length < 2) {
      throw const FormatException('Timetable needs a headway and stations');
    }
    return Timetable(
      line: map['line'] as String,
      firstTrainMin: _parseClock(map['firstTrain'] as String),
      lastTrainMin: _parseClock(map['lastTrain'] as String),
      headwayMin: headway,
      runMinutes: map['runMinutesBetweenStations'] as int,
      stations: stations,
    );
  }

  final String line;
  final int firstTrainMin;
  final int lastTrainMin;
  final int headwayMin;
  final int runMinutes;
  final List<Station> stations;

  /// "06:20" -> 380.
  static int _parseClock(String text) {
    final parts = text.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static String _formatClock(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() => {
    'line': line,
    'firstTrain': _formatClock(firstTrainMin),
    'lastTrain': _formatClock(lastTrainMin),
    'headwayMin': headwayMin,
    'runMinutesBetweenStations': runMinutes,
    'stations': [for (final s in stations) s.toMap()],
  };

  /// The next [count] trains at station [index], both directions merged.
  NextTrains nextTrains(int index, DateTime now, {int count = 3}) {
    final last = stations.length - 1;
    final midnight = DateTime(now.year, now.month, now.day);
    final nowMin = now.hour * 60 + now.minute;
    // (offset from the terminal, destination). A terminal only has trains
    // leaving towards the other end.
    final directions = [
      if (index < last) (index * runMinutes, stations[last].name),
      if (index > 0) ((last - index) * runMinutes, stations.first.name),
    ];

    final upcoming = <(int, String)>[];
    for (final (offset, towards) in directions) {
      for (
        var depart = firstTrainMin;
        depart <= lastTrainMin;
        depart += headwayMin
      ) {
        final at = depart + offset;
        if (at >= nowMin) upcoming.add((at, towards));
      }
    }
    upcoming.sort((a, b) => a.$1.compareTo(b.$1));

    if (upcoming.isEmpty) {
      final firstHere = directions
          .map((d) => firstTrainMin + d.$1)
          .reduce((a, b) => a < b ? a : b);
      final day = nowMin < firstHere
          ? midnight
          : midnight.add(const Duration(days: 1));
      return NextTrains(
        trains: const [],
        resumesAt: day.add(Duration(minutes: firstHere)),
      );
    }
    return NextTrains(
      trains: [
        for (final (at, towards) in upcoming.take(count))
          NextTrain(
            time: midnight.add(Duration(minutes: at)),
            minutesAway: at - nowMin,
            towards: towards,
          ),
      ],
    );
  }
}
