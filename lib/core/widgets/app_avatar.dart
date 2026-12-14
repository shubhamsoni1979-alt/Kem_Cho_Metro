import 'package:material_ui/material_ui.dart';

import '../models/avatar_config.dart';
import '../theme/app_spacing.dart';
import 'avatar/avatar_painters.dart';

enum AppAvatarSize {
  small(AppSpacing.avatarSm),
  medium(AppSpacing.avatarMd),
  large(AppSpacing.avatarLg),
  sticker(AppSpacing.avatarSticker);

  const AppAvatarSize(this.dimension);
  final double dimension;
}

/// Head-and-shoulders avatar in a circle, for chat lists, stickers and
/// headers. Painters are cached by config, so lists do not repaint.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required AvatarConfig this.config,
    this.size = AppAvatarSize.medium,
    this.semanticLabel,
  }) : seed = 0;

  /// Legacy: builds the look from `avatar_seed`.
  const AppAvatar.seed({
    super.key,
    required this.seed,
    this.size = AppAvatarSize.medium,
    this.semanticLabel,
  }) : config = null;

  final AvatarConfig? config;
  final int seed;
  final AppAvatarSize size;

  /// For example the rider's nickname. Null hides the avatar from screen
  /// readers (use when a name is already shown next to it).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final avatar = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size.dimension),
        painter: AvatarBustPainter.of(config ?? AvatarConfig.fromSeed(seed)),
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: avatar)
        : Semantics(image: true, label: label, child: avatar);
  }
}
