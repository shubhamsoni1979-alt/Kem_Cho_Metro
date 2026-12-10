import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/avatar_config.dart';
import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../data/profile.dart';
import '../data/profile_repository.dart';
import 'auth_providers.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

/// The signed-in rider's profile. Reloads when the user signs in or out.
final myProfileProvider = FutureProvider.autoDispose<Profile>((ref) {
  ref.watch(isSignedInProvider.select((s) => s.value));
  return ref.watch(profileRepositoryProvider).fetchMyProfile();
});

/// Saving state for the avatar editor.
final avatarSaveProvider =
    AsyncNotifierProvider.autoDispose<AvatarSaveController, void>(
      AvatarSaveController.new,
    );

class AvatarSaveController extends ActionNotifier {
  Future<bool> save(AvatarConfig config) async {
    final ok = await run(
      () => ref.read(profileRepositoryProvider).updateAvatar(config),
    );
    if (ok) ref.invalidate(myProfileProvider);
    return ok;
  }
}

/// Saving state for the nickname on the profile screen.
final nicknameSaveProvider =
    AsyncNotifierProvider.autoDispose<NicknameSaveController, void>(
      NicknameSaveController.new,
    );

class NicknameSaveController extends ActionNotifier {
  Future<bool> save(String nickname) async {
    final ok = await run(
      () => ref.read(profileRepositoryProvider).updateName(nickname),
    );
    if (ok) ref.invalidate(myProfileProvider);
    return ok;
  }
}
