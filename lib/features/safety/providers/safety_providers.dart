import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/report_reason.dart';
import '../data/safety_repository.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>(
  (ref) => SupabaseSafetyRepository(ref.watch(supabaseClientProvider)),
);

/// Riders I blocked. Used to hide them at once; the server hides them too.
/// While loading or on error it is empty, and the server still filters.
final blockedUsersProvider = AsyncNotifierProvider<BlockedUsers, Set<String>>(
  BlockedUsers.new,
  retry: (_, _) => null,
);

class BlockedUsers extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() {
    ref.watch(isSignedInProvider.select((s) => s.value));
    return ref.watch(safetyRepositoryProvider).fetchBlocked();
  }

  /// Blocks [userId] and hides them right away.
  Future<void> block(String userId) async {
    await ref.read(safetyRepositoryProvider).block(userId);
    state = AsyncData({...?state.value, userId});
  }
}

/// Messages I reported. Hidden for me at once; three reports hide them for
/// everyone.
final reportedMessagesProvider =
    NotifierProvider<ReportedMessages, Set<String>>(ReportedMessages.new);

class ReportedMessages extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(isSignedInProvider.select((s) => s.value));
    return const {};
  }

  void add(String messageId) => state = {...state, messageId};
}

/// The report sheet's Submit button.
final reportProvider =
    AsyncNotifierProvider.autoDispose<ReportController, void>(
      ReportController.new,
    );

class ReportController extends ActionNotifier {
  Future<bool> report({
    required String targetUserId,
    String? messageId,
    required ReportReason reason,
  }) async {
    final ok = await run(
      () => ref
          .read(safetyRepositoryProvider)
          .report(
            targetUserId: targetUserId,
            messageId: messageId,
            reason: reason,
          ),
    );
    if (ok && messageId != null) {
      ref.read(reportedMessagesProvider.notifier).add(messageId);
    }
    return ok;
  }
}
