import 'package:material_ui/material_ui.dart';

import '../models/avatar_config.dart';
import 'avatar/avatar_painters.dart';

export 'avatar/avatar_painters.dart' show AvatarPose, avatarBodyAspect;

/// Full-body avatar with a soft ground shadow, for the map and the editor.
/// [size] is the height; the width follows the body's proportions.
class AppAvatarBody extends StatelessWidget {
  const AppAvatarBody({
    super.key,
    required this.config,
    required this.size,
    this.pose = AvatarPose.stand,
    this.semanticLabel,
  });

  final AvatarConfig config;
  final double size;
  final AvatarPose pose;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final body = RepaintBoundary(
      child: CustomPaint(
        size: Size(size * avatarBodyAspect, size),
        painter: AvatarBodyPainter.of(config, pose),
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: body)
        : Semantics(image: true, label: label, child: body);
  }
}
