import 'package:flutter/foundation.dart';

import '../../auth/data/profile.dart';
import '../../home/data/map_presence.dart';
import '../../home/data/station.dart';

/// What the server says about check-ins right now. Stations are the
/// timetable ids (1-18), not list positions.
@immutable
class CheckinSnapshot {
  const CheckinSnapshot({
    this.countsByStationId = const {},
    this.myStationId,
    this.ridersHere = const [],
  });

  static const CheckinSnapshot empty = CheckinSnapshot();

  /// Active riders per station id, including me.
  final Map<int, int> countsByStationId;

  /// Where I'm checked in, or null.
  final int? myStationId;

  /// Other riders at my station (empty unless I'm checked in).
  final List<MapRider> ridersHere;

  /// Reads one row of `riders_at_my_station()`.
  static MapRider riderFromMap(Map<String, dynamic> map) {
    final profile = Profile.fromMap(map);
    return MapRider(
      id: profile.id,
      name: profile.name,
      avatar: profile.avatar,
      friendStatus: FriendStatus.fromName(map['friend_status']),
    );
  }

  /// Converts to map positions. Ids that are not on the line are skipped.
  MapPresence toPresence(List<Station> stations, Profile? me) {
    final indexOf = {for (final (i, s) in stations.indexed) s.id: i};
    final myIndex = indexOf[myStationId];
    return MapPresence(
      countsByStation: {
        for (final e in countsByStationId.entries)
          if (indexOf[e.key] != null) indexOf[e.key]!: e.value,
      },
      me: me == null
          ? null
          : MapRider(id: me.id, name: me.name, avatar: me.avatar),
      myStation: myIndex,
      ridersHere: myIndex == null ? const [] : ridersHere,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CheckinSnapshot &&
      mapEquals(other.countsByStationId, countsByStationId) &&
      other.myStationId == myStationId &&
      listEquals(other.ridersHere, ridersHere);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(
      countsByStationId.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    myStationId,
    Object.hashAll(ridersHere),
  );
}
