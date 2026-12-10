import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/avatar_config.dart';
import '../../../core/utils/app_failure.dart';
import 'profile.dart';

/// Reads and writes the signed-in user's row in `profiles`. RLS lets users
/// change only their own row; the database also validates every value.
abstract interface class ProfileRepository {
  Future<Profile> fetchMyProfile();
  Future<void> updateName(String name);
  Future<void> updateAvatar(AvatarConfig config);
}

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  static const AppFailure nicknameTaken = AppFailure(
    'That nickname is taken. Try another one.',
  );

  // Postgres error codes.
  static const String _uniqueViolation = '23505';
  static const String _checkViolation = '23514';

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AppFailure('Your session ended. Please log in again.');
    }
    return id;
  }

  @override
  Future<Profile> fetchMyProfile() async {
    try {
      final row = await _client
          .from('profiles')
          .select(Profile.columns)
          .eq('id', _userId)
          .single();
      return Profile.fromMap(row);
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<void> updateName(String name) => _update({'name': name.trim()});

  @override
  Future<void> updateAvatar(AvatarConfig config) =>
      _update({'avatar': config.toMap()});

  Future<void> _update(Map<String, dynamic> values) async {
    try {
      await _client.from('profiles').update(values).eq('id', _userId);
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  /// Turns any error into a friendly [AppFailure].
  @visibleForTesting
  static AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      if (error.code == _uniqueViolation) return nicknameTaken;
      if (error.code == _checkViolation) {
        return const AppFailure("That value isn't allowed. Try another one.");
      }
    }
    return AppFailure.unknown;
  }
}
