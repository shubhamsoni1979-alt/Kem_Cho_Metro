import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/providers/profile_providers.dart';
import '../providers/timetable_providers.dart';
import 'next_train_chips.dart';

/// "Kem cho, NAME!", the selected station and its next trains.
class GreetingCard extends ConsumerWidget {
  const GreetingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final name = ref.watch(myProfileProvider.select((p) => p.value?.name));
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name == null ? 'Kem cho!' : 'Kem cho, $name!',
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          const _SelectedStationName(),
          const SizedBox(height: AppSpacing.md),
          const NextTrainChips(),
        ],
      ),
    );
  }
}

class _SelectedStationName extends ConsumerWidget {
  const _SelectedStationName();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedStationProvider);
    final name = ref.watch(
      timetableProvider.select((t) => t.value?.stations[index].name),
    );
    return Text(
      name == null ? 'Next trains' : 'Next trains at $name',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: context.colors.muted),
    );
  }
}
