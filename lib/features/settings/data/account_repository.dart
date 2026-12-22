import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'account_privacy.dart';

/// Server-side privacy choices and account deletion.
abstract interface class AccountRepository {
  Future<AccountPrivacy> fetchPrivacy();
  Future<void> savePrivacy(AccountPrivacy privacy);

  /// Deletes my account and everything in it, for good. The caller signs
  /// out afterwards.
  Future<void> deleteAccount();
}

class SupabaseAccountRepository implements AccountRepository {
  const SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  static const AppFailure signedOut = AppFailure(
    'Your session ended. Please log in again.',
  );
  static const AppFailure deleteFailed = AppFailure(
    "We couldn't delete your account. Check your connection and try again.",
  );

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw signedOut;
    return id;
  }

  @override
  Future<AccountPrivacy> fetchPrivacy() async {
    try {
      final rows = await _client.rpc<List<dynamic>>('my_privacy');
      if (rows.isEmpty) throw signedOut;
      return AccountPrivacy.fromMap(rows.first as Map<String, dynamic>);
    } on AppFailure {
      rethrow;
    } on Object {
      throw AppFailure.unknown;
    }
  }

  @override
  Future<void> savePrivacy(AccountPrivacy privacy) async {
    try {
      await _client.from('profiles').update(privacy.toMap()).eq('id', _userId);
    } on AppFailure {
      rethrow;
    } on Object {
      throw AppFailure.unknown;
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      // The function deletes the user in the access token, nobody else.
      await _client.functions.invoke(
        'delete-account',
        body: const {'confirm': 'DELETE'},
      );
    } on FunctionException catch (error) {
      throw error.status == 401 ? signedOut : deleteFailed;
    } on Object {
      throw deleteFailed;
    }
  }
}
