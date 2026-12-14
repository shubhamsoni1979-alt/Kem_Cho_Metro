import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../game/screens/game_screen.dart';
import '../data/ride_session.dart';
import '../providers/ride_providers.dart';
import '../widgets/chat_composer.dart';
import '../widgets/locked_ride_view.dart';
import '../widgets/ride_chat_view.dart';
import '../widgets/ride_countdown.dart';

/// The ride room: locked until the server confirms I'm at a station, then
/// a live chat for 45 minutes. When time is up the chat clears and locks.
class RideRoomScreen extends ConsumerStatefulWidget {
  const RideRoomScreen({super.key});

  @override
  ConsumerState<RideRoomScreen> createState() => _RideRoomScreenState();
}

class _RideRoomScreenState extends ConsumerState<RideRoomScreen> {
  /// Set when my session ran out while I was in the room.
  bool _ended = false;

  @override
  Widget build(BuildContext context) {
    ref.listen<RideSession?>(activeRideProvider.select((s) => s.value), (
      previous,
      next,
    ) {
      if (previous != null && next == null) {
        setState(() => _ended = true);
      } else if (next != null && _ended) {
        setState(() => _ended = false);
      }
    });
    final ride = ref.watch(activeRideProvider);
    final open = ride.value != null;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Icon(Icons.train_rounded, color: context.colors.orange),
            const SizedBox(width: AppSpacing.sm),
            const Flexible(
              child: Text('Ride room', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          if (open)
            IconButton(
              tooltip: 'Find a rider to play tic-tac-toe',
              icon: const Icon(Icons.grid_3x3_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GameScreen()),
              ),
            ),
          if (open)
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.screenHorizontal),
              child: Center(widthFactor: 1, child: RideCountdown()),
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
            if (session != null) return const RideChatView();
            if (_ended) return const _RideEnded();
            return const LockedRideView();
          },
        ),
      ),
    );
  }
}

/// After the session expires: a banner, the start button and a locked box.
class _RideEnded extends StatelessWidget {
  const _RideEnded();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            color: colors.card,
            child: Row(
              children: [
                Icon(Icons.info_rounded, color: colors.orange),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Your ride ended. Messages are cleared.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Expanded(child: LockedRideView()),
        ChatComposer(enabled: false, onSend: (_) async => false),
      ],
    );
  }
}
