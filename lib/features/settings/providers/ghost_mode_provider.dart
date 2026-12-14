import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local_storage.dart';
import '../data/privacy_repository.dart';

final privacyRepositoryProvider = Provider<PrivacyRepository>(
  (ref) => PrivacyRepository(ref.watch(sharedPreferencesProvider)),
);

/// Ghost mode hides my station from friends. ON by default.
final ghostModeProvider = NotifierProvider<GhostModeNotifier, bool>(
  GhostModeNotifier.new,
);

class GhostModeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(privacyRepositoryProvider).loadGhostMode();

  Future<void> set(bool value) async {
    state = value;
    await ref.read(privacyRepositoryProvider).saveGhostMode(value);
  }
}
