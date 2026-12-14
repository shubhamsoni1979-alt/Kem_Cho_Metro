import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/map_presence.dart';

/// Who is where on the map. Empty until check-ins exist (M4 feeds this from
/// the checkins table); the map then shows the static street layer only.
final mapPresenceProvider = Provider<AsyncValue<MapPresence>>(
  (ref) => const AsyncData(MapPresence.empty),
);
