import 'package:flutter/foundation.dart';

import '../../../core/models/avatar_config.dart';
import '../../home/data/map_presence.dart';

/// One row of my friends list: a friend, or a request either way.
@immutable
class FriendEntry {
  const FriendEntry({
    required this.friendshipId,
    required this.rider,
    required this.accepted,
    required this.incoming,
    required this.createdAt,
  });

  /// Reads a `friend_list()` row.
  factory FriendEntry.fromMap(Map<String, dynamic> map) {
    final avatar = map['other_avatar'];
    final seed = map['other_avatar_seed'];
    final accepted = map['status'] == 'accepted';
    final incoming = map['incoming'] == true;
    return FriendEntry(
      friendshipId: map['friendship_id'] as String,
      rider: MapRider(
        id: map['other_id'] as String,
        name: map['other_name'] as String,
        avatar: avatar is Map<String, dynamic>
            ? AvatarConfig.fromMap(avatar)
            : AvatarConfig.fromSeed(seed is int ? seed : 0),
        friendStatus: accepted
            ? FriendStatus.friends
            : incoming
            ? FriendStatus.incoming
            : FriendStatus.requested,
      ),
      accepted: accepted,
      incoming: incoming,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  final String friendshipId;

  /// The other rider.
  final MapRider rider;
  final bool accepted;

  /// They sent the request to me.
  final bool incoming;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is FriendEntry &&
      other.friendshipId == friendshipId &&
      other.rider == rider &&
      other.accepted == accepted &&
      other.incoming == incoming &&
      other.createdAt == createdAt;

  @override
  int get hashCode =>
      Object.hash(friendshipId, rider, accepted, incoming, createdAt);
}

/// My list split the way the Friends screen shows it.
@immutable
class FriendLists {
  const FriendLists({
    this.friends = const [],
    this.incoming = const [],
    this.sent = const [],
  });

  factory FriendLists.from(Iterable<FriendEntry> entries) {
    final friends = <FriendEntry>[];
    final incoming = <FriendEntry>[];
    final sent = <FriendEntry>[];
    for (final e in entries) {
      (e.accepted
              ? friends
              : e.incoming
              ? incoming
              : sent)
          .add(e);
    }
    friends.sort(
      (a, b) =>
          a.rider.name.toLowerCase().compareTo(b.rider.name.toLowerCase()),
    );
    return FriendLists(friends: friends, incoming: incoming, sent: sent);
  }

  /// Accepted friends, A to Z.
  final List<FriendEntry> friends;

  /// Requests to me, newest first.
  final List<FriendEntry> incoming;

  /// My requests waiting for an answer, newest first.
  final List<FriendEntry> sent;

  @override
  bool operator ==(Object other) =>
      other is FriendLists &&
      listEquals(other.friends, friends) &&
      listEquals(other.incoming, incoming) &&
      listEquals(other.sent, sent);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(friends),
    Object.hashAll(incoming),
    Object.hashAll(sent),
  );
}
