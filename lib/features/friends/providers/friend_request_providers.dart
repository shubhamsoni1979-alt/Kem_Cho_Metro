import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../data/friend_repository.dart';

final friendRepositoryProvider = Provider<FriendRepository>(
  (ref) => SupabaseFriendRepository(ref.watch(supabaseClientProvider)),
);

/// Riders I sent a request to in this session, so "Add" turns into
/// "Requested" at once instead of after the next reload.
final sentRequestsProvider = NotifierProvider<SentRequests, Set<String>>(
  SentRequests.new,
);

class SentRequests extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(String userId) => state = {...state, userId};
}

/// One "Add" button's sending state, per rider.
final friendRequestProvider = AsyncNotifierProvider.autoDispose
    .family<FriendRequestController, void, String>(FriendRequestController.new);

class FriendRequestController extends ActionNotifier {
  FriendRequestController(this.userId);

  final String userId;

  Future<bool> send() async {
    final ok = await run(
      () => ref.read(friendRepositoryProvider).sendRequest(userId),
    );
    if (ok) ref.read(sentRequestsProvider.notifier).add(userId);
    return ok;
  }
}
