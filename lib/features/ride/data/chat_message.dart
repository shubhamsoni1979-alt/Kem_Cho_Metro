import 'package:flutter/foundation.dart';

import '../../../core/models/avatar_config.dart';

/// Where my own message is on its way to the server.
enum SendStatus { sent, sending, failed }

/// What a message holds.
enum MessageKind {
  text,

  /// The sender's avatar, drawn big.
  sticker,

  /// A voice note. Shown only; recording comes later.
  voice;

  static MessageKind fromName(Object? name) => MessageKind.values.firstWhere(
    (k) => k.name == name,
    orElse: () => MessageKind.text,
  );
}

/// Length and waveform of a voice note, from `meta`.
@immutable
class VoiceMeta {
  const VoiceMeta({required this.duration, required this.bars});

  /// Reads `{duration_ms: int, bars: [0..1, ...]}`; bad values fall back.
  factory VoiceMeta.fromMap(Map<String, dynamic> meta) {
    final ms = meta['duration_ms'];
    final bars = meta['bars'];
    return VoiceMeta(
      duration: Duration(milliseconds: ms is num ? ms.toInt() : 0),
      bars: bars is List
          ? [
              for (final b in bars)
                if (b is num) b.toDouble().clamp(0, 1),
            ]
          : const [],
    );
  }

  final Duration duration;

  /// Bar heights from 0 to 1.
  final List<double> bars;
}

/// One ride room message.
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.userId,
    required this.senderName,
    required this.avatar,
    required this.body,
    required this.createdAt,
    this.kind = MessageKind.text,
    this.meta = const {},
    this.status = SendStatus.sent,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final avatar = map['avatar'];
    final seed = map['avatar_seed'];
    return ChatMessage(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      senderName: map['sender_name'] as String,
      avatar: avatar is Map<String, dynamic>
          ? AvatarConfig.fromMap(avatar)
          : AvatarConfig.fromSeed(seed is int ? seed : 0),
      body: (map['body'] as String?) ?? '',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      kind: MessageKind.fromName(map['kind']),
      meta: map['meta'] is Map<String, dynamic>
          ? map['meta'] as Map<String, dynamic>
          : const {},
    );
  }

  /// Longest message, matching the database check.
  static const int maxLength = 300;

  final String id;
  final String userId;
  final String senderName;
  final AvatarConfig avatar;
  final String body;
  final DateTime createdAt;
  final MessageKind kind;

  /// Extra data for some kinds (see [VoiceMeta]).
  final Map<String, dynamic> meta;
  final SendStatus status;

  ChatMessage copyWith({
    String? senderName,
    AvatarConfig? avatar,
    SendStatus? status,
  }) => ChatMessage(
    id: id,
    userId: userId,
    senderName: senderName ?? this.senderName,
    avatar: avatar ?? this.avatar,
    body: body,
    createdAt: createdAt,
    kind: kind,
    meta: meta,
    status: status ?? this.status,
  );

  @override
  bool operator ==(Object other) =>
      other is ChatMessage &&
      other.id == id &&
      other.userId == userId &&
      other.senderName == senderName &&
      other.avatar == avatar &&
      other.body == body &&
      other.createdAt == createdAt &&
      other.kind == kind &&
      mapEquals(other.meta, meta) &&
      other.status == status;

  @override
  int get hashCode =>
      Object.hash(id, userId, senderName, avatar, body, createdAt, status);
}
