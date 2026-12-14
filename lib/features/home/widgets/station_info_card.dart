import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../settings/providers/ghost_mode_provider.dart';
import '../data/map_presence.dart';
import '../providers/map_providers.dart';
import '../providers/timetable_providers.dart';
import 'next_train_chips.dart';
import 'who_is_here_sheet.dart';

/// Below the map: the selected station, its next trains, "Who's here (N)"
/// and the Ghost mode switch.
class StationInfoCard extends ConsumerWidget {
  const StationInfoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedStationProvider);
    final name = ref.watch(
      timetableProvider.select((t) => t.value?.stations[index].name),
    );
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
          _WhoIsHereButton(index: index, stationName: name ?? ''),
          const SizedBox(height: AppSpacing.sm),
          const _GhostModeSwitch(),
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
    final presence = ref.watch(mapPresenceProvider).value ?? MapPresence.empty;
    final count = presence.countAt(index);
    final atMyStation = presence.myStation == index;
    return AppButton(
      label: "Who's here ($count)",
      icon: Icons.people_alt_rounded,
      variant: AppButtonVariant.outlined,
      onPressed: () => showWhoIsHere(
        context,
        stationName: stationName,
        count: count,
        riders: atMyStation ? presence.ridersHere : null,
      ),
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
