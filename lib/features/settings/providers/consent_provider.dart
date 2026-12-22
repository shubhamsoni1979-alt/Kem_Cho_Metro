import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local_storage.dart';
import '../data/consent_repository.dart';

final consentRepositoryProvider = Provider<ConsentRepository>(
  (ref) => ConsentRepository(ref.watch(sharedPreferencesProvider)),
);

/// Whether the first-launch data notice was accepted on this phone.
final consentProvider = NotifierProvider<ConsentNotifier, bool>(
  ConsentNotifier.new,
);

class ConsentNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(consentRepositoryProvider).load();

  Future<void> accept() async {
    state = true;
    await ref.read(consentRepositoryProvider).accept();
  }
}
