import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../providers/ride_providers.dart';

/// "Open for 44:59". Only this chip rebuilds every second.
class RideCountdown extends ConsumerWidget {
  const RideCountdown({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(rideRemainingProvider);
    if (left == null) return const SizedBox.shrink();
    final colors = context.colors;
    final text = formatCountdown(left);
    return Semantics(
      label: 'Room open for ${left.inMinutes} minutes',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_rounded, color: colors.orange),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'Open for $text',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
