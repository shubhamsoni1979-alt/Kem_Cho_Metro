import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/checkin_repository.dart';
import '../data/checkin_snapshot.dart';

final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => SupabaseCheckinRepository(ref.watch(supabaseClientProvider)),
);

/// How often check-ins reload while the app is open.
const Duration checkinRefresh = Duration(seconds: 60);

/// Check-ins right now. Lives only while a screen shows it, and reloads
/// every [checkinRefresh] while the app is in the foreground.
final checkinSnapshotProvider = FutureProvider.autoDispose<CheckinSnapshot>(
  (ref) {
    ref.watch(isSignedInProvider.select((s) => s.value));
    final timer = Timer.periodic(checkinRefresh, (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) {
        ref.invalidateSelf();
      }
    });
    ref.onDispose(timer.cancel);
    return ref.watch(checkinRepositoryProvider).fetch();
  },
  // No automatic retry: the card offers Retry and the timer reloads anyway.
  retry: (_, _) => null,
);

/// The "Check in here" button.
final checkInProvider =
    AsyncNotifierProvider.autoDispose<CheckInController, void>(
      CheckInController.new,
    );

class CheckInController extends ActionNotifier {
  Future<bool> checkIn(int stationId) async {
    final ok = await run(
      () => ref.read(checkinRepositoryProvider).checkIn(stationId),
    );
    if (ok) ref.invalidate(checkinSnapshotProvider);
    return ok;
  }
}
