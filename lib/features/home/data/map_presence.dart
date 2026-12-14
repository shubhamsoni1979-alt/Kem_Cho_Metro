import 'package:flutter/foundation.dart';

import '../../../core/models/avatar_config.dart';

/// Where a friend request between me and another rider stands.
enum FriendStatus {
  none,

  /// I sent a request and they haven't answered.
  requested,

  /// They sent me a request.
  incoming,
  friends;

  static FriendStatus fromName(Object? name) => FriendStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => FriendStatus.none,
  );
}

/// A rider shown on the map or in "Who's here".
@immutable
class MapRider {
  const MapRider({
    required this.id,
    required this.name,
    required this.avatar,
    this.friendStatus = FriendStatus.none,
  });

  final String id;
  final String name;
  final AvatarConfig avatar;
  final FriendStatus friendStatus;

  @override
  bool operator ==(Object other) =>
      other is MapRider &&
      other.id == id &&
      other.name == name &&
      other.avatar == avatar &&
      other.friendStatus == friendStatus;

  @override
  int get hashCode => Object.hash(id, name, avatar, friendStatus);
}

/// A friend who shares their station (Ghost mode off).
@immutable
class FriendOnMap {
  const FriendOnMap({required this.rider, required this.station});

  final MapRider rider;
  final int station;

  @override
  bool operator ==(Object other) =>
      other is FriendOnMap && other.rider == rider && other.station == station;

  @override
  int get hashCode => Object.hash(rider, station);
}

/// Who is where, as the map needs it. Strangers away from my station are
/// only ever counts, never names or avatars.
@immutable
class MapPresence {
  const MapPresence({
    this.countsByStation = const {},
    this.me,
    this.myStation,
    this.ridersHere = const [],
    this.friends = const [],
  });

  static const MapPresence empty = MapPresence();

  /// Active riders per station index (including me).
  final Map<int, int> countsByStation;
  final MapRider? me;

  /// Where I'm checked in, or null.
  final int? myStation;

  /// Other riders at my station.
  final List<MapRider> ridersHere;
  final List<FriendOnMap> friends;

  int countAt(int station) => countsByStation[station] ?? 0;

  @override
  bool operator ==(Object other) =>
      other is MapPresence &&
      mapEquals(other.countsByStation, countsByStation) &&
      other.me == me &&
      other.myStation == myStation &&
      listEquals(other.ridersHere, ridersHere) &&
      listEquals(other.friends, friends);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(
      countsByStation.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    me,
    myStation,
    Object.hashAll(ridersHere),
    Object.hashAll(friends),
  );
}
