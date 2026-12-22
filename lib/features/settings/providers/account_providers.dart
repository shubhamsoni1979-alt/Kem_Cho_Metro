import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/account_privacy.dart';
import '../data/account_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => SupabaseAccountRepository(ref.watch(supabaseClientProvider)),
);

/// My server-side privacy choices. A switch moves at once and moves back if
/// saving fails.
final accountPrivacyProvider =
    AsyncNotifierProvider.autoDispose<AccountPrivacyNotifier, AccountPrivacy>(
      AccountPrivacyNotifier.new,
      retry: (_, _) => null,
    );

class AccountPrivacyNotifier extends AsyncNotifier<AccountPrivacy> {
  /// Saves run one after another, so quick taps end on the last choice.
  Future<void> _queue = Future.value();

  /// What the server has, to go back to when a save fails.
  late AccountPrivacy _saved;

  @override
  Future<AccountPrivacy> build() async {
    ref.watch(isSignedInProvider.select((s) => s.value));
    return _saved = await ref.watch(accountRepositoryProvider).fetchPrivacy();
  }

  Future<Object?> setRideQuietly(bool value) =>
      _save((p) => p.copyWith(rideQuietly: value));

  Future<Object?> setReceiveRequests(bool value) =>
      _save((p) => p.copyWith(receiveRequests: value));

  /// Returns the error if saving failed, otherwise null.
  Future<Object?> _save(AccountPrivacy Function(AccountPrivacy) change) {
    final current = state.value;
    if (current == null) return Future.value();
    final next = change(current);
    state = AsyncData(next);
    final repository = ref.read(accountRepositoryProvider);
    final result = _queue.then<Object?>((_) async {
      try {
        await repository.savePrivacy(next);
        _saved = next;
        return null;
      } on Object catch (error) {
        if (ref.mounted) state = AsyncData(_saved);
        return error;
      }
    });
    _queue = result;
    return result;
  }
}

/// Deletes the account, then signs out on this phone.
final deleteAccountProvider =
    AsyncNotifierProvider.autoDispose<DeleteAccountController, void>(
      DeleteAccountController.new,
    );

class DeleteAccountController extends ActionNotifier {
  /// What the rider has to type.
  static const String confirmWord = 'DELETE';

  Future<bool> delete() async {
    final account = ref.read(accountRepositoryProvider);
    final auth = ref.read(authRepositoryProvider);
    // Signing out closes the dialog before this finishes; stay alive so the
    // result still reaches the caller.
    final link = ref.keepAlive();
    try {
      return await run(() async {
        await account.deleteAccount();
        await auth.signOut();
      });
    } finally {
      link.close();
    }
  }
}
