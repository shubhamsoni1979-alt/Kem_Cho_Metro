import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/avatar_ring.dart';

/// Grid of starter avatars; the chosen one gets the orange ring.
class AvatarSeedPicker extends StatelessWidget {
  const AvatarSeedPicker({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  final int count;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Each cell fits a large avatar plus its ring, whatever the screen width.
  static const double _cellExtent =
      AppSpacing.avatarLg +
      (AppSpacing.ringWidth + AppSpacing.ringGap) * 2 +
      AppSpacing.md * 2;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _cellExtent,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
      ),
      itemBuilder: (_, seed) {
        final isSelected = seed == selected;
        const avatar = AppAvatarSize.large;
        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Avatar ${seed + 1}',
          excludeSemantics: true,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onSelected(seed),
            child: Center(
              child: FittedBox(
                child: isSelected
                    ? AvatarRing(
                        child: AppAvatar.seed(seed: seed, size: avatar),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(
                          AppSpacing.ringWidth + AppSpacing.ringGap,
                        ),
                        child: AppAvatar.seed(seed: seed, size: avatar),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
