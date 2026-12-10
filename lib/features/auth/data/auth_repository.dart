import 'package:supabase_flutter/supabase_flutter.dart';

/// The only place that talks to Supabase Auth.
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient _client;

  bool get isSignedIn => _client.auth.currentSession != null;

  /// Emits the current sign-in state immediately, then every change
  /// (sign in, sign out, or a session that expired and could not refresh).
  Stream<bool> watchSignedIn() async* {
    yield isSignedIn;
    yield* _client.auth.onAuthStateChange.map((state) => state.session != null);
  }
}
