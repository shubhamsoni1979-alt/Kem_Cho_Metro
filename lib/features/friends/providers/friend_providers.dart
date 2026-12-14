import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../safety/providers/safety_providers.dart';
import '../data/friend_entry.dart';
import 'friend_request_providers.dart';

/// Everything from the server, newest first, live.
final friendEntriesProvider = StreamProvider.autoDispose<List<FriendEntry>>(
  (ref) => ref.watch(friendRepositoryProvider).watchFriends(),
  retry: (_, _) => null,
);

/// Friends, requests to me and my requests. Riders I blocked disappear at
/// once (the server drops them too).
final friendListsProvider = Provider.autoDispose<AsyncValue<FriendLists>>((
  ref,
) {
  final blocked = ref.watch(blockedUsersProvider).value ?? const {};
  return ref
      .watch(friendEntriesProvider)
      .whenData(
        (entries) => FriendLists.from(
          entries.where((e) => !blocked.contains(e.rider.id)),
        ),
      );
});

/// How many requests wait for my answer (the badge).
final incomingRequestCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(
    friendListsProvider.select((v) => v.value?.incoming.length ?? 0),
  ),
);

/// Accept, decline, cancel or unfriend: one per friendship row.
final friendActionProvider = AsyncNotifierProvider.autoDispose
    .family<FriendAction, void, String>(FriendAction.new);

class FriendAction extends ActionNotifier {
  FriendAction(this.friendshipId);

  final String friendshipId;

  Future<bool> accept() =>
      _run(() => ref.read(friendRepositoryProvider).accept(friendshipId));

  /// Cancel my request, decline theirs, or unfriend.
  Future<bool> remove() =>
      _run(() => ref.read(friendRepositoryProvider).remove(friendshipId));

  Future<bool> _run(Future<void> Function() action) async {
    final ok = await run(action);
    // Reload now instead of waiting for the live update.
    if (ok) ref.invalidate(friendEntriesProvider);
    return ok;
  }
}
