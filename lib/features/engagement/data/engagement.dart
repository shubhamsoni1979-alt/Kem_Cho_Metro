import 'package:flutter/foundation.dart';

import '../../../core/utils/ist_date.dart';

/// My ride streak and totals.
@immutable
class UserStats {
  const UserStats({this.streak = 0, this.lastRideDate, this.rides = 0});

  factory UserStats.fromMap(Map<String, dynamic> map) {
    final last = map['last_ride_date'];
    return UserStats(
      streak: (map['streak'] as num?)?.toInt() ?? 0,
      lastRideDate: last is String
          ? DateTime.tryParse('${last}T00:00:00Z')
          : null,
      rides: (map['rides'] as num?)?.toInt() ?? 0,
    );
  }

  static const UserStats empty = UserStats();

  /// Days in a row, as stored at the last ride.
  final int streak;

  /// The Ahmedabad date of my last ride.
  final DateTime? lastRideDate;
  final int rides;

  /// The streak as of [now]: it still counts today if I rode yesterday,
  /// and is 0 once a whole day was missed.
  int currentStreak(DateTime now) {
    final last = lastRideDate;
    if (last == null) return 0;
    final missed = IstDate.of(now).difference(last).inDays;
    return missed <= 1 ? streak : 0;
  }

  /// I already rode today (Ahmedabad date).
  bool rodeToday(DateTime now) =>
      lastRideDate != null && IstDate.of(now) == lastRideDate;

  @override
  bool operator ==(Object other) =>
      other is UserStats &&
      other.streak == streak &&
      other.lastRideDate == lastRideDate &&
      other.rides == rides;

  @override
  int get hashCode => Object.hash(streak, lastRideDate, rides);
}

/// Today's three quests.
@immutable
class DailyQuests {
  const DailyQuests({
    this.saidHi = false,
    this.playedGame = false,
    this.addedFriend = false,
  });

  factory DailyQuests.fromMap(Map<String, dynamic> map) => DailyQuests(
    saidHi: map['said_hi'] == true,
    playedGame: map['played_game'] == true,
    addedFriend: map['added_friend'] == true,
  );

  /// Sent a message in the ride room.
  final bool saidHi;

  /// Played a game with someone.
  final bool playedGame;

  /// Sent a friend request.
  final bool addedFriend;

  static const int total = 3;

  int get done => [saidHi, playedGame, addedFriend].where((d) => d).length;

  @override
  bool operator ==(Object other) =>
      other is DailyQuests &&
      other.saidHi == saidHi &&
      other.playedGame == playedGame &&
      other.addedFriend == addedFriend;

  @override
  int get hashCode => Object.hash(saidHi, playedGame, addedFriend);
}
