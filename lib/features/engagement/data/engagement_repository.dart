import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'engagement.dart';

/// Streak, stamps and quests. Only the server writes them (start-ride
/// records each ride); the app reads its own rows.
abstract interface class EngagementRepository {
  Future<UserStats> fetchStats();

  /// Station id -> when I first rode from it.
  Future<Map<int, DateTime>> fetchStamps();

  Future<DailyQuests> fetchQuests();
}

class SupabaseEngagementRepository implements EngagementRepository {
  const SupabaseEngagementRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserStats> fetchStats() => _guard(() async {
    // RLS returns only my row; none until my first ride.
    final row = await _client
        .from('user_stats')
        .select('streak, last_ride_date, rides')
        .maybeSingle();
    return row == null ? UserStats.empty : UserStats.fromMap(row);
  });

  @override
  Future<Map<int, DateTime>> fetchStamps() => _guard(() async {
    final rows = await _client.from('stamps').select('station, first_at');
    return {
      for (final row in rows)
        (row['station'] as num).toInt(): DateTime.parse(
          row['first_at'] as String,
        ).toLocal(),
    };
  });

  @override
  Future<DailyQuests> fetchQuests() => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('daily_quests');
    return rows.isEmpty
        ? const DailyQuests()
        : DailyQuests.fromMap(rows.first as Map<String, dynamic>);
  });

  Future<T> _guard<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on Object catch (error) {
      throw error is AppFailure ? error : AppFailure.unknown;
    }
  }
}
