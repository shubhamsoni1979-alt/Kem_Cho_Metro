import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/profile_providers.dart';
import '../../checkin/providers/checkin_providers.dart';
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
  if (stations == null) return const AsyncData(MapPresence.empty);
  return snapshot.whenData((s) => s.toPresence(stations, me));
});
