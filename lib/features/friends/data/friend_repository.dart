import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'friend_entry.dart';

/// Friend requests and friends. The database decides who may do what
/// (RLS and triggers); this only asks.
abstract interface class FriendRepository {
  /// Sends a request to [userId]. Sending twice is harmless.
  Future<void> sendRequest(String userId);

  /// My friends and requests, newest first, updated live.
  Stream<List<FriendEntry>> watchFriends();

  /// Accepts a request sent to me.
  Future<void> accept(String friendshipId);

  /// Cancels my request, declines theirs, or unfriends.
  Future<void> remove(String friendshipId);
}

class SupabaseFriendRepository implements FriendRepository {
  const SupabaseFriendRepository(this._client);

  final SupabaseClient _client;

  static const String _uniqueViolation = '23505';

  static const AppFailure requestLimit = AppFailure(
    "You've sent 20 requests today. Try again tomorrow.",
  );
  static const AppFailure notAccepting = AppFailure(
    "This rider isn't taking friend requests.",
  );
  static const AppFailure notAllowed = AppFailure(
    "You can't do that with this rider.",
  );

  @override
  Future<void> sendRequest(String userId) async {
    try {
      // from_user and status are set by the database (RLS checks them).
      await _client.from('friendships').insert({'to_user': userId});
    } on Object catch (error) {
      // A request between us already exists: nothing more to do.
      if (error is PostgrestException && error.code == _uniqueViolation) {
        return;
      }
      throw mapError(error);
    }
  }

  @override
  Stream<List<FriendEntry>> watchFriends() => _client
      .from('friendships')
      .stream(primaryKey: ['id'])
      // Any change reloads the list with names and avatars.
      .asyncMap((_) => _fetch())
      .handleError((Object error) => throw mapError(error));

  Future<List<FriendEntry>> _fetch() async {
    final rows = await _client.rpc<List<dynamic>>('friend_list');
    return [
      for (final row in rows) FriendEntry.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> accept(String friendshipId) async {
    try {
      final rows = await _client
          .from('friendships')
          .update({'status': 'accepted'})
          .eq('id', friendshipId)
          .select('id');
      // RLS hides rows I may not accept, so nothing changes.
      if (rows.isEmpty) throw notAllowed;
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<void> remove(String friendshipId) async {
    try {
      await _client.from('friendships').delete().eq('id', friendshipId);
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @visibleForTesting
  static AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      if (error.message.contains('request_limit')) return requestLimit;
      if (error.message.contains('not_accepting')) return notAccepting;
      if (error.code == '42501') return notAllowed;
    }
    return AppFailure.unknown;
  }
}
