import 'package:flutter/foundation.dart';

import '../../../core/models/avatar_config.dart';

/// Where my own message is on its way to the server.
enum SendStatus { sent, sending, failed }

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
      body: map['body'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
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
  final SendStatus status;

  ChatMessage copyWith({SendStatus? status}) => ChatMessage(
    id: id,
    userId: userId,
    senderName: senderName,
    avatar: avatar,
    body: body,
    createdAt: createdAt,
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
      other.status == status;

  @override
  int get hashCode =>
      Object.hash(id, userId, senderName, avatar, body, createdAt, status);
}
