import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/utils/app_failure.dart';
import '../../checkin/providers/checkin_providers.dart';
import '../../settings/providers/ghost_mode_provider.dart';
import '../providers/map_providers.dart';
import '../providers/timetable_providers.dart';
import 'next_train_chips.dart';
import 'who_is_here_sheet.dart';

/// Below the map: the selected station, its next trains, "Check in here",
/// "Who's here (N)" and the Ghost mode switch.
class StationInfoCard extends ConsumerWidget {
  const StationInfoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedStationProvider);
    final station = ref.watch(
      timetableProvider.select((t) => t.value?.stations[index]),
    );
    final name = station?.name;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name ?? 'Station', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Next trains',
            style: textTheme.bodyMedium?.copyWith(color: context.colors.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
          const NextTrainChips(),
          const SizedBox(height: AppSpacing.lg),
          if (station != null)
            _CheckInButton(
              index: index,
              stationId: station.id,
              stationName: station.name,
            ),
          const SizedBox(height: AppSpacing.sm),
          _WhoIsHereButton(index: index, stationName: name ?? ''),
          const _PresenceError(),
          const SizedBox(height: AppSpacing.sm),
          const _GhostModeSwitch(),
        ],
      ),
    );
  }
}

class _CheckInButton extends ConsumerWidget {
  const _CheckInButton({
    required this.index,
    required this.stationId,
    required this.stationName,
  });

  final int index;
  final int stationId;
  final String stationName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final here = ref.watch(
      mapPresenceProvider.select((p) => p.value?.myStation == index),
    );
    final loading = ref.watch(checkInProvider.select((s) => s.isLoading));
    return AppButton(
      label: here ? 'Checked in · Stay 20 more min' : 'Check in here',
      icon: here ? Icons.check_circle_rounded : Icons.where_to_vote_rounded,
      isLoading: loading,
      onPressed: () async {
        final ok = await ref.read(checkInProvider.notifier).checkIn(stationId);
        if (!context.mounted) return;
        if (ok) {
          showAppSnack(context, 'Checked in at $stationName for 20 minutes.');
        } else {
          showAppSnack(
            context,
            AppFailure.messageOf(ref.read(checkInProvider).error),
            isError: true,
          );
        }
      },
    );
  }
}

/// Shown when check-ins couldn't load and there's nothing to show yet.
class _PresenceError extends ConsumerWidget {
  const _PresenceError();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failed = ref.watch(
      mapPresenceProvider.select((p) => p.hasError && !p.hasValue),
    );
    if (!failed) return const SizedBox.shrink();
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: colors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              "Couldn't load riders.",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(checkinSnapshotProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _WhoIsHereButton extends ConsumerWidget {
  const _WhoIsHereButton({required this.index, required this.stationName});

  final int index;
  final String stationName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      mapPresenceProvider.select((p) => p.value?.countAt(index) ?? 0),
    );
    return AppButton(
      label: "Who's here ($count)",
      icon: Icons.people_alt_rounded,
      variant: AppButtonVariant.outlined,
      onPressed: () =>
          showWhoIsHere(context, index: index, stationName: stationName),
    );
  }
}

class _GhostModeSwitch extends ConsumerWidget {
  const _GhostModeSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ghost = ref.watch(ghostModeProvider);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: ghost,
      onChanged: ref.read(ghostModeProvider.notifier).set,
      title: const Text('Ghost mode'),
      subtitle: Text(
        ghost
            ? "Friends can't see your station."
            : 'Friends can see which station you are at.',
      ),
    );
  }
}
