import 'package:material_ui/material_ui.dart';

import '../../../core/models/avatar_config.dart';

/// A rider's public profile (the `profiles` row, without private columns).
@immutable
class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.avatarSeed,
    this.customAvatar,
    this.createdAt,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    final avatar = map['avatar'];
    final seed = map['avatar_seed'];
    return Profile(
      id: map['id'] as String,
      name: map['name'] as String,
      avatarSeed: seed is int ? seed : 0,
      customAvatar: avatar is Map<String, dynamic>
          ? AvatarConfig.fromMap(avatar)
          : null,
      createdAt: map['created_at'] is String
          ? DateTime.tryParse(map['created_at'] as String)?.toLocal()
          : null,
    );
  }

  /// The columns the app may read (see the profiles migration).
  static const String columns = 'id, name, avatar_seed, avatar, created_at';

  final String id;
  final String name;
  final int avatarSeed;

  /// Set once the rider saves in the avatar editor.
  final AvatarConfig? customAvatar;

  /// When the account was made. Null if unknown.
  final DateTime? createdAt;

  /// How long new-account limits last (no links, slower messages).
  static const Duration newAccountPeriod = Duration(hours: 24);

  /// True in the first 24 hours. Unknown counts as new (the safe side).
  bool isNewAt(DateTime now) {
    final created = createdAt;
    return created == null || now.difference(created) < newAccountPeriod;
  }

  /// The look to draw: the saved one, or the one from the sign-up seed.
  AvatarConfig get avatar => customAvatar ?? AvatarConfig.fromSeed(avatarSeed);

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'avatar_seed': avatarSeed,
    'avatar': customAvatar?.toMap(),
    'created_at': createdAt?.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.id == id &&
      other.name == name &&
      other.avatarSeed == avatarSeed &&
      other.customAvatar == customAvatar &&
      other.createdAt == createdAt;

  @override
  int get hashCode =>
      Object.hash(id, name, avatarSeed, customAvatar, createdAt);
}
