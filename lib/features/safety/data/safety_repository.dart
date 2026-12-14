import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'report_reason.dart';

/// Reports and blocks. The database decides who is reported (the message's
/// author) and hides a message after three reports.
abstract interface class SafetyRepository {
  /// Reports [targetUserId], about [messageId] if given.
  Future<void> report({
    required String targetUserId,
    String? messageId,
    required ReportReason reason,
  });

  /// Blocks [userId]: we stop seeing each other everywhere.
  Future<void> block(String userId);

  /// The riders I blocked.
  Future<Set<String>> fetchBlocked();
}

class SupabaseSafetyRepository implements SafetyRepository {
  const SupabaseSafetyRepository(this._client);

  final SupabaseClient _client;

  static const String _uniqueViolation = '23505';

  @override
  Future<void> report({
    required String targetUserId,
    String? messageId,
    required ReportReason reason,
  }) async {
    try {
      await _client.from('reports').insert({
        'target_user_id': targetUserId,
        'message_id': ?messageId,
        'reason': reason.code,
      });
    } on Object catch (error) {
      // Already reported this message: that's fine.
      if (error is PostgrestException && error.code == _uniqueViolation) {
        return;
      }
      throw mapError(error);
    }
  }

  @override
  Future<void> block(String userId) async {
    try {
      await _client.from('blocks').insert({'blocked_id': userId});
    } on Object catch (error) {
      if (error is PostgrestException && error.code == _uniqueViolation) {
        return;
      }
      throw mapError(error);
    }
  }

  @override
  Future<Set<String>> fetchBlocked() async {
    try {
      final rows = await _client.from('blocks').select('blocked_id');
      return {for (final row in rows) row['blocked_id'] as String};
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @visibleForTesting
  static AppFailure mapError(Object error) =>
      error is AppFailure ? error : AppFailure.unknown;
}
