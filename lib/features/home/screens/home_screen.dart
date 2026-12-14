import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/screens/profile_screen.dart';
import '../../checkin/providers/checkin_providers.dart';
import '../../engagement/widgets/today_card.dart';
import '../../friends/widgets/requests_badge.dart';
import '../../ride/screens/ride_room_screen.dart';
import '../../settings/widgets/theme_toggle_button.dart';
import '../providers/timetable_providers.dart';
import '../widgets/greeting_card.dart';
import '../widgets/map/map_view.dart';
import '../widgets/station_info_card.dart';
import '../widgets/station_tile.dart';

/// Greeting with the next trains, then the 18 stations of the line.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuilds only when the timetable finishes loading, never on the timer.
    final timetable = ref.watch(timetableProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kem Cho Metro'),
        actions: [
          IconButton(
            tooltip: 'Ride room',
            icon: const Icon(Icons.forum_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RideRoomScreen()),
            ),
          ),
          const FriendsButton(),
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: timetable.when(
          loading: () => const LoadingView(message: 'Loading the line...'),
          error: (_, _) => ErrorView(
            title: "Couldn't load the timetable",
            message: 'Please try again.',
            onRetry: () => ref.invalidate(timetableProvider),
          ),
          data: (t) {
            if (t.stations.isEmpty) {
              return const EmptyState(
                icon: Icons.train_rounded,
                title: 'No stations yet',
                message: 'The station list is empty.',
              );
            }
            final count = t.stations.length;
            // Header rows before the station tiles.
            final header = <Widget>[
              const GreetingCard(),
              const SizedBox(height: AppSpacing.md),
              MapView(stations: t.stations),
              const SizedBox(height: AppSpacing.cardGap),
              const StationInfoCard(),
              const SizedBox(height: AppSpacing.cardGap),
              const TodayCard(),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'All stations',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
            ];
            return RefreshIndicator(
              // Pull down to reload check-ins. Errors show in the card.
              onRefresh: () {
                TodayCard.refreshEngagementFrom(ref);
                return ref
                    .refresh(checkinSnapshotProvider.future)
                    .then((_) {}, onError: (Object _) {});
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                itemCount: header.length + count,
                itemBuilder: (_, i) {
                  if (i < header.length) return header[i];
                  final index = i - header.length;
                  return StationTile(
                    key: ValueKey(t.stations[index].id),
                    station: t.stations[index],
                    index: index,
                    count: count,
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
