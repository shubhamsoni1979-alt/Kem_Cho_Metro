import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/supabase_client.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

/// True when a user is signed in. `distinct` skips token-refresh events that
/// do not change the answer, so the auth gate does not rebuild needlessly.
final isSignedInProvider = StreamProvider<bool>(
  (ref) => ref.watch(authRepositoryProvider).watchSignedIn().distinct(),
);
