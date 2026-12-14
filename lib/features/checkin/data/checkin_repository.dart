import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'checkin_snapshot.dart';

/// Check-ins at stations. The server sets the 20-minute expiry and decides
/// who may see whom; this app only sends a station id.
abstract interface class CheckinRepository {
  /// Counts per station, my station, and the riders at my station.
  Future<CheckinSnapshot> fetch();

  /// Checks me in at [stationId] (1-18) for 20 minutes. Checking in again
  /// moves me, or restarts the 20 minutes.
  Future<void> checkIn(int stationId);
}

class SupabaseCheckinRepository implements CheckinRepository {
  const SupabaseCheckinRepository(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AppFailure('Your session ended. Please log in again.');
    }
    return id;
  }

  @override
  Future<CheckinSnapshot> fetch() async {
    try {
      final userId = _userId;
      // Three reads in parallel; Future.wait rethrows the first error.
      final results = await Future.wait<Object?>([
        _client.rpc<List<dynamic>>('station_counts'),
        // RLS returns my row only while it is active.
        _client
            .from('checkins')
            .select('station')
            .eq('user_id', userId)
            .maybeSingle(),
        _client.rpc<List<dynamic>>('riders_at_my_station'),
      ]);
      final counts = results[0]! as List<dynamic>;
      final mine = results[1] as Map<String, dynamic>?;
      final riders = results[2]! as List<dynamic>;
      return CheckinSnapshot(
        countsByStationId: {
          for (final row in counts.cast<Map<String, dynamic>>())
            (row['station'] as num).toInt(): (row['riders'] as num).toInt(),
        },
        myStationId: (mine?['station'] as num?)?.toInt(),
        ridersHere: [
          for (final row in riders.cast<Map<String, dynamic>>())
            CheckinSnapshot.riderFromMap(row),
        ],
      );
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<void> checkIn(int stationId) async {
    try {
      // No coordinates and no expiry: a trigger sets expires_at.
      await _client.from('checkins').upsert({
        'user_id': _userId,
        'station': stationId,
      }, onConflict: 'user_id');
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @visibleForTesting
  static AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is AuthException) {
      return const AppFailure('Your session ended. Please log in again.');
    }
    return AppFailure.unknown;
  }
}
