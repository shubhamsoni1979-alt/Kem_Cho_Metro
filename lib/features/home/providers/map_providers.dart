import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/profile_providers.dart';
import '../../checkin/providers/checkin_providers.dart';
import '../../safety/providers/safety_providers.dart';
import '../data/map_presence.dart';
import 'timetable_providers.dart';

/// Who is where on the map, from the check-ins. Keeps the last good value
/// while reloading, so the map doesn't flicker every 60 seconds.
final mapPresenceProvider = Provider.autoDispose<AsyncValue<MapPresence>>((
  ref,
) {
  final snapshot = ref.watch(checkinSnapshotProvider);
  final stations = ref.watch(
    timetableProvider.select((t) => t.value?.stations),
  );
  final me = ref.watch(myProfileProvider.select((p) => p.value));
  final blocked = ref.watch(blockedUsersProvider).value ?? const {};
  if (stations == null) return const AsyncData(MapPresence.empty);
  return snapshot.whenData((s) {
    final presence = s.toPresence(stations, me);
    if (blocked.isEmpty) return presence;
    // Hide blocked riders at once; the server hides them on the next load.
    return MapPresence(
      countsByStation: presence.countsByStation,
      me: presence.me,
      myStation: presence.myStation,
      ridersHere: [
        for (final r in presence.ridersHere)
          if (!blocked.contains(r.id)) r,
      ],
      friends: [
        for (final f in presence.friends)
          if (!blocked.contains(f.rider.id)) f,
      ],
    );
  });
});
