import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Pinned prompt at the top of the ride room, to get people talking.
class IcebreakerBar extends StatelessWidget {
  const IcebreakerBar({super.key});

  static const String prompt = 'Icebreaker: where are you headed today?';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
            child: Text(prompt, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
