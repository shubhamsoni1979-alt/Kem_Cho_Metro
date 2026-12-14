import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/avatar_config.dart';
import '../../../core/utils/app_failure.dart';
import '../../ride/data/chat_message.dart';

/// Private messages with one friend. RLS only shows and accepts messages
/// between current friends who haven't blocked each other.
///
/// Rows carry no names: messages come back with an empty sender name, and
/// the caller fills in who sent them.
abstract interface class DmRepository {
  /// Up to [limit] messages with [friendId], newest first, older than
  /// [before] when given.
  Future<List<ChatMessage>> fetchPage(
    String friendId, {
    DateTime? before,
    int limit = pageSize,
  });

  /// Messages [friendId] sends me from now on.
  Stream<ChatMessage> watchIncoming(String friendId);

  /// Sends a message with the app-made [id]. Stickers have no [body].
  Future<void> send({
    required String id,
    required String toUser,
    required MessageKind kind,
    String body = '',
  });

  static const int pageSize = 50;
}

class SupabaseDmRepository implements DmRepository {
  const SupabaseDmRepository(this._client);

  final SupabaseClient _client;

  static const String _columns =
      'id, from_user, to_user, kind, meta, body, created_at';

  static const AppFailure notFriends = AppFailure(
    'You can only message friends.',
  );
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

  @override
  Future<List<ChatMessage>> fetchPage(
    String friendId, {
    DateTime? before,
    int limit = DmRepository.pageSize,
  }) async {
    try {
      // RLS already limits rows to my own conversations, so "the friend is
      // on either side" means "between me and the friend".
      var query = _client
          .from('dm_messages')
          .select(_columns)
          .or('from_user.eq.$friendId,to_user.eq.$friendId');
      if (before != null) {
        query = query.lt('created_at', before.toUtc().toIso8601String());
      }
      final rows = await query
          .order('created_at', ascending: false)
          .limit(limit);
      return [for (final row in rows) fromRow(row)];
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Stream<ChatMessage> watchIncoming(String friendId) {
    RealtimeChannel? channel;
    late final StreamController<ChatMessage> controller;
    controller = StreamController<ChatMessage>(
      onListen: () {
        channel = _client
            .channel('dm-$friendId')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'dm_messages',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'from_user',
                value: friendId,
              ),
              callback: (payload) {
                if (!controller.isClosed) {
                  controller.add(fromRow(payload.newRecord));
                }
              },
            )
            // The client reconnects by itself after a dropped connection.
            .subscribe();
      },
      onCancel: () async {
        final c = channel;
        if (c != null) await _client.removeChannel(c);
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> send({
    required String id,
    required String toUser,
    required MessageKind kind,
    String body = '',
  }) async {
    try {
      await _client.from('dm_messages').insert({
        'id': id,
        'to_user': toUser,
        'kind': kind.name,
        'body': body,
      });
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  /// A `dm_messages` row as a chat message without a sender name.
  @visibleForTesting
  static ChatMessage fromRow(Map<String, dynamic> row) => ChatMessage(
    id: row['id'] as String,
    userId: row['from_user'] as String,
    senderName: '',
    avatar: AvatarConfig.fromSeed(0),
    body: (row['body'] as String?) ?? '',
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    kind: MessageKind.fromName(row['kind']),
    meta: row['meta'] is Map<String, dynamic>
        ? row['meta'] as Map<String, dynamic>
        : const {},
  );

  @visibleForTesting
  static AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      if (error.message.contains('rate_limited')) return tooFast;
      if (error.message.contains('blocked_words')) return blockedWords;
      if (error.message.contains('links_not_allowed')) return noLinks;
      if (error.message.contains('banned')) return banned;
      // RLS refused the row: not friends any more, or blocked.
      if (error.code == '42501') return notFriends;
    }
    return AppFailure.unknown;
  }
}
