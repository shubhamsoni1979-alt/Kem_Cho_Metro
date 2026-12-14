import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../home/providers/timetable_providers.dart';
import '../providers/ride_providers.dart';
import '../widgets/locked_ride_view.dart';
import '../widgets/ride_countdown.dart';

/// The ride room: locked until the server confirms I'm at a station, then
/// open for 45 minutes. Locks again by itself when time is up.
class RideRoomScreen extends ConsumerWidget {
  const RideRoomScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ride = ref.watch(activeRideProvider);
    final open = ride.value != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride room'),
        actions: [
          if (open)
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.screenHorizontal),
              child: Center(child: RideCountdown()),
            ),
        ],
      ),
      body: SafeArea(
        child: ride.when(
          skipLoadingOnRefresh: true,
          loading: () => const LoadingView(message: 'Checking your ride...'),
          error: (error, _) => ErrorView(
            title: "Couldn't open the ride room",
            message: AppFailure.messageOf(error),
            onRetry: () => ref.invalidate(activeRideProvider),
          ),
          data: (session) {
            if (session == null) return const LockedRideView();
            return _OpenRoom(stationId: session.stationId);
          },
        ),
      ),
    );
  }
}

class _OpenRoom extends ConsumerWidget {
  const _OpenRoom({required this.stationId});

  final int stationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(
      timetableProvider.select(
        (t) => t.value?.stations
            .where((s) => s.id == stationId)
            .map((s) => s.name)
            .firstOrNull,
      ),
    );
    return EmptyState(
      icon: Icons.forum_rounded,
      title: "You're in the ride room",
      message: name == null
          ? 'Riders on the metro can chat here.'
          : 'You boarded at $name. Riders on the metro can chat here.',
    );
  }
}
