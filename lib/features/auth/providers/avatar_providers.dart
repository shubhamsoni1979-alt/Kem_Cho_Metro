import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/avatar_config.dart';
import '../../../data/supabase_client.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

/// Saving state for the avatar editor: loading while saving, error on
/// failure. Disposed when the editor closes.
final avatarSaveProvider =
    AsyncNotifierProvider.autoDispose<AvatarSaveNotifier, void>(
      AvatarSaveNotifier.new,
    );

class AvatarSaveNotifier extends AsyncNotifier<void> {
  /// Synchronous, so the editor starts idle instead of loading.
  @override
  void build() {}

  /// Returns true when the avatar was saved.
  Future<bool> save(AvatarConfig config) async {
    if (state.isLoading) return false; // Ignore double taps.
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).updateAvatar(config),
    );
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}
