import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Rounded card (radius 20, padding 16) with a soft shadow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child});

  final Widget child;

  static const List<BoxShadow> _shadow = [
    BoxShadow(
      color: AppColors.shadow,
      blurRadius: AppSpacing.lg,
      offset: Offset(0, AppSpacing.xs),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: _shadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: child,
      ),
    );
  }
}
