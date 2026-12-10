import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Story-style orange gradient ring (3px) around an avatar bust, with a thin
/// background-coloured gap so the ring reads clearly.
class AvatarRing extends StatelessWidget {
  const AvatarRing({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.orange2, colors.orange],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.ringWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.background,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.ringGap),
            child: child,
          ),
        ),
      ),
    );
  }
}
