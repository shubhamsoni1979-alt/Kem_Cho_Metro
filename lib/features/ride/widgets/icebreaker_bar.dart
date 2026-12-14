import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../engagement/data/icebreakers.dart';
import '../../home/providers/timetable_providers.dart';

/// Pinned question at the top of the ride room, to get people talking.
/// It changes every day (see [Icebreakers]).
class IcebreakerBar extends ConsumerWidget {
  const IcebreakerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final question = Icebreakers.forDay(ref.watch(clockProvider)());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Row(
        children: [
          Icon(Icons.push_pin_rounded, color: colors.orange),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Icebreaker: $question',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
