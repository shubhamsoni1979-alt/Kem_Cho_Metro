import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'chat_message.dart';

/// The ride room. RLS only lets riders with an active session read or send.
abstract interface class ChatRepository {
  /// The newest messages, newest first, updated live.
  Stream<List<ChatMessage>> watchRoom();

  /// Sends a message with the app-made [id]. Stickers have no [body].
  /// The server fills in the sender.
  Future<void> send({
    required String id,
    required MessageKind kind,
    String body = '',
  });
}

class SupabaseChatRepository implements ChatRepository {
  const SupabaseChatRepository(this._client);

  final SupabaseClient _client;

  /// How many messages the room keeps on screen.
  static const int limit = 100;

  static const AppFailure tooFast = AppFailure(
    'Slow down a little. Try again in a second.',
  );
  static const AppFailure blockedWords = AppFailure(
    "That message has words that aren't allowed.",
  );
  static const AppFailure noLinks = AppFailure(
    "New accounts can't share links in the first 24 hours.",
  );
  static const AppFailure banned = AppFailure(
    'Your account is suspended, so you can’t send messages.',
  );
  static const AppFailure noRide = AppFailure(
    'Your ride ended, so you can’t send messages.',
  );

  @override
  Stream<List<ChatMessage>> watchRoom() => _client
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('room', 'ew')
      .order('created_at', ascending: false)
      .limit(limit)
      .map((rows) => [for (final row in rows) ChatMessage.fromMap(row)])
      .handleError((Object error) => throw mapError(error));

  @override
  Future<void> send({
    required String id,
    required MessageKind kind,
    String body = '',
  }) async {
    try {
      await _client.from('messages').insert({
        'id': id,
        'kind': kind.name,
        'body': body,
      });
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @visibleForTesting
  static AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      if (error.message.contains('rate_limited')) return tooFast;
      if (error.message.contains('blocked_words')) return blockedWords;
      if (error.message.contains('links_not_allowed')) return noLinks;
      if (error.message.contains('banned')) return banned;
      // RLS refused the row: no active ride session.
      if (error.code == '42501') return noRide;
    }
    return AppFailure.unknown;
  }
}
