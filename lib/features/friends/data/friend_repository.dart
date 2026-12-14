import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';

/// Friend requests. M4 only sends them; M8 adds the rest.
abstract interface class FriendRepository {
  /// Sends a request to [userId]. Sending twice is harmless.
  Future<void> sendRequest(String userId);
}

class SupabaseFriendRepository implements FriendRepository {
  const SupabaseFriendRepository(this._client);

  final SupabaseClient _client;

  static const String _uniqueViolation = '23505';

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

  @visibleForTesting
  static AppFailure mapError(Object error) =>
      error is AppFailure ? error : AppFailure.unknown;
}
