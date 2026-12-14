import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../../home/providers/timetable_providers.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../data/location_source.dart';
import '../data/ride_repository.dart';
import '../data/ride_session.dart';

final locationSourceProvider = Provider<LocationSource>(
  (ref) => const GeolocatorLocationSource(),
);

final rideRepositoryProvider = Provider<RideRepository>(
  (ref) => SupabaseRideRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(locationSourceProvider),
  ),
);

/// My open ride session, or null when the ride room is locked. Turns null
/// by itself when the session expires, without a restart.
final activeRideProvider =
    AsyncNotifierProvider.autoDispose<ActiveRide, RideSession?>(
      ActiveRide.new,
      retry: (_, _) => null,
    );

class ActiveRide extends AsyncNotifier<RideSession?> {
  Timer? _expiry;

  @override
  Future<RideSession?> build() async {
    ref.watch(isSignedInProvider.select((s) => s.value));
    ref.onDispose(() => _expiry?.cancel());
    final session = await ref.watch(rideRepositoryProvider).fetchActive();
    _scheduleExpiry(session);
    return session;
  }

  /// Shows a session that was just opened.
  void open(RideSession session) {
    _scheduleExpiry(session);
    state = AsyncData(session);
  }

  void _scheduleExpiry(RideSession? session) {
    _expiry?.cancel();
    if (session == null) return;
    final left = session.expiresAt.difference(ref.read(clockProvider)());
    if (left <= Duration.zero) {
      // Already over: lock on the next microtask, after build returns.
      _expiry = Timer(Duration.zero, _lock);
      return;
    }
    _expiry = Timer(left, _lock);
  }

  void _lock() {
    if (ref.mounted) state = const AsyncData(null);
  }
}

/// Time left in the ride room, ticking every second. Null when locked.
final rideRemainingProvider = Provider.autoDispose<Duration?>((ref) {
  final session = ref.watch(activeRideProvider.select((s) => s.value));
  if (session == null) return null;
  final timer = Timer(const Duration(seconds: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final left = session.expiresAt.difference(ref.watch(clockProvider)());
  return left.isNegative ? Duration.zero : left;
});

/// The "I'm on the metro" button.
final startRideProvider =
    AsyncNotifierProvider.autoDispose<StartRideController, void>(
      StartRideController.new,
    );

class StartRideController extends ActionNotifier {
  Future<bool> start() async {
    RideSession? session;
    final ok = await run(() async {
      session = await ref.read(rideRepositoryProvider).startRide();
    });
    final opened = session;
    if (ok && opened != null) {
      ref.read(activeRideProvider.notifier).open(opened);
      // The server just counted this ride (streak and stamp).
      refreshEngagement(ref);
    }
    return ok;
  }
}
