import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/avatar_config.dart';

/// Reads and writes the signed-in user's row in `profiles`.
abstract interface class ProfileRepository {
  Future<void> updateAvatar(AvatarConfig config);
}

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  /// RLS allows users to update only their own row; the database also
  /// checks the avatar's shape (see the M1b migration).
  @override
  Future<void> updateAvatar(AvatarConfig config) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AuthException('Not signed in');
    await _client
        .from('profiles')
        .update({'avatar': config.toMap()})
        .eq('id', userId);
  }
}
