import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../data/timetable.dart';
import '../providers/timetable_providers.dart';

/// The next three trains as chips. This is the only part of Home that
/// rebuilds on the 30-second timer.
class NextTrainChips extends ConsumerWidget {
  const NextTrainChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nextTrainsProvider);
    final textTheme = Theme.of(context).textTheme;
    return next.when(
      loading: () => Text('Loading trains...', style: textTheme.bodyMedium),
      error: (_, _) => Row(
        children: [
          Expanded(
            child: Text(
              "Couldn't load the timetable.",
              style: textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(timetableProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (data) {
        final resumesAt = data.resumesAt;
        if (data.trains.isEmpty && resumesAt != null) {
          return Row(
            children: [
              Icon(Icons.bedtime_rounded, color: context.colors.muted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Service resumes at ${formatClock(context, resumesAt)}',
                  style: textTheme.bodyLarge,
                ),
              ),
            ],
          );
        }
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [for (final train in data.trains) _TrainChip(train)],
        );
      },
    );
  }
}

class _TrainChip extends StatelessWidget {
  const _TrainChip(this.train);

  final NextTrain train;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final clock = formatClock(context, train.time);
    final away = formatMinutesAway(train.minutesAway);
    return Semantics(
      label: 'Train to ${train.towards} $away, at $clock',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(color: colors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              away,
              style: textTheme.titleMedium?.copyWith(color: colors.text),
            ),
            Text(
              '$clock · to ${train.towards}',
              style: textTheme.bodySmall?.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
