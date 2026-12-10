import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';

enum SignUpOutcome {
  /// Signed in straight away (email confirmation is off).
  signedIn,

  /// Account created; the user must confirm their email, then log in.
  confirmEmail,
}

/// Sign in, sign up and sign out. Errors come out as [AppFailure] with a
/// friendly message.
abstract interface class AuthRepository {
  bool get isSignedIn;
  Stream<bool> watchSignedIn();
  Future<void> signIn({required String email, required String password});
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String nickname,
    required int avatarSeed,
  });
  Future<bool> isNicknameAvailable(String nickname);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  static const AppFailure wrongCredentials = AppFailure(
    'Wrong email or password.',
  );
  static const AppFailure emailTaken = AppFailure(
    'An account with this email already exists. Try logging in.',
  );
  static const AppFailure nicknameRejected = AppFailure(
    'That nickname is taken or not allowed. Try another one.',
  );

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  /// Emits the current state immediately, then every change (sign in, sign
  /// out, or a session that expired and could not refresh).
  @override
  Stream<bool> watchSignedIn() async* {
    yield isSignedIn;
    yield* _client.auth.onAuthStateChange.map((state) => state.session != null);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String nickname,
    required int avatarSeed,
  }) async {
    final AuthResponse response;
    try {
      // The database trigger creates the profile from this metadata.
      response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'nickname': nickname.trim(), 'avatar_seed': avatarSeed},
      );
    } on Object catch (error) {
      throw mapError(error, duringSignUp: true);
    }
    if (response.session != null) return SignUpOutcome.signedIn;
    // With email confirmation on, Supabase hides existing emails by
    // returning a user with no identities instead of an error.
    final identities = response.user?.identities;
    if (identities != null && identities.isEmpty) throw emailTaken;
    return SignUpOutcome.confirmEmail;
  }

  @override
  Future<bool> isNicknameAvailable(String nickname) async {
    try {
      return await _client.rpc<bool>(
        'is_name_available',
        params: {'p_name': nickname.trim()},
      );
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Object {
      // Offline: still clear the session on this phone.
      await _client.auth.signOut(scope: SignOutScope.local);
    }
  }

  /// Turns any error into a friendly [AppFailure].
  @visibleForTesting
  static AppFailure mapError(Object error, {bool duringSignUp = false}) {
    if (error is AppFailure) return error;
    if (error is AuthRetryableFetchException) return AppFailure.network;
    if (error is AuthException) {
      switch (error.code) {
        case 'invalid_credentials':
          return wrongCredentials;
        case 'email_exists' || 'user_already_exists':
          return emailTaken;
        case 'email_not_confirmed':
          return const AppFailure(
            'Please confirm your email first. Check your inbox.',
          );
        case 'weak_password':
          return const AppFailure(
            'Choose a stronger password with at least 8 characters.',
          );
        case 'over_request_rate_limit' || 'over_email_send_rate_limit':
          return const AppFailure(
            'Too many tries. Please wait a minute and try again.',
          );
        case 'signup_disabled':
          return const AppFailure('Sign-ups are closed right now.');
      }
      // The profile trigger rejected the nickname (taken or invalid).
      if (duringSignUp && error.statusCode == '500') return nicknameRejected;
    }
    return AppFailure.unknown;
  }
}
