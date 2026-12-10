import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppAvatarSize {
  small(AppSpacing.avatarSm),
  medium(AppSpacing.avatarMd),
  large(AppSpacing.avatarLg);

  const AppAvatarSize(this.dimension);
  final double dimension;
}

/// Cartoon circle avatar drawn from an int [seed]. The same seed always gives
/// the same face. No network images; cheap to rebuild in lists.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.seed,
    this.size = AppAvatarSize.medium,
    this.semanticLabel,
  });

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
        painter: _AvatarPainter(AvatarTraits.fromSeed(seed)),
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: avatar)
        : Semantics(image: true, label: label, child: avatar);
  }
}

/// The looks picked from a seed. Public so the sign-up picker can reuse it.
@immutable
class AvatarTraits {
  const AvatarTraits({
    required this.background,
    required this.skin,
    required this.hairColor,
    required this.hairStyle,
    required this.eyeStyle,
    required this.smileWidth,
  });

  factory AvatarTraits.fromSeed(int seed) {
    var state = (seed & _mask32) ^ 0x9E3779B9;
    int next(int range) {
      // xorshift32, masked so phones and web give identical results.
      state ^= (state << 13) & _mask32;
      state ^= state >> 17;
      state ^= (state << 5) & _mask32;
      state &= _mask32;
      return state % range;
    }

    return AvatarTraits(
      background:
          AvatarPalette.backgrounds[next(AvatarPalette.backgrounds.length)],
      skin: AvatarPalette.skinTones[next(AvatarPalette.skinTones.length)],
      hairColor: AvatarPalette.hair[next(AvatarPalette.hair.length)],
      hairStyle: next(hairStyles),
      eyeStyle: next(eyeStyles),
      smileWidth: next(smileWidths),
    );
  }

  static const int _mask32 = 0xFFFFFFFF;
  static const int hairStyles = 3;
  static const int eyeStyles = 3;
  static const int smileWidths = 3;

  final Color background;
  final Color skin;
  final Color hairColor;
  final int hairStyle;
  final int eyeStyle;
  final int smileWidth;

  @override
  bool operator ==(Object other) =>
      other is AvatarTraits &&
      other.background == background &&
      other.skin == skin &&
      other.hairColor == hairColor &&
      other.hairStyle == hairStyle &&
      other.eyeStyle == eyeStyle &&
      other.smileWidth == smileWidth;

  @override
  int get hashCode =>
      Object.hash(background, skin, hairColor, hairStyle, eyeStyle, smileWidth);
}

/// Draws the face in proportions of the avatar size, so it scales cleanly.
class _AvatarPainter extends CustomPainter {
  const _AvatarPainter(this.traits);

  final AvatarTraits traits;

  // Proportions of the avatar diameter.
  static const double _faceCenterY = 0.56;
  static const double _faceRadius = 0.30;
  static const double _hairRadius = 0.33;
  static const double _eyeOffsetX = 0.11;
  static const double _eyeY = 0.53;
  static const double _eyeRadius = 0.035;
  static const double _mouthY = 0.66;
  static const double _strokeWidth = 0.03;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final center = Offset(d / 2, d / 2);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: d / 2)),
    );

    canvas.drawCircle(center, d / 2, Paint()..color = traits.background);

    final faceCenter = Offset(d / 2, d * _faceCenterY);
    final hairPaint = Paint()..color = traits.hairColor;

    // Long hair sits behind the face.
    if (traits.hairStyle == 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(d * 0.22, d * 0.28, d * 0.78, d * 0.86),
          Radius.circular(d * 0.2),
        ),
        hairPaint,
      );
    }

    canvas.drawCircle(
      faceCenter,
      d * _faceRadius,
      Paint()..color = traits.skin,
    );

    // Hair cap over the top of the head.
    final capRect = Rect.fromCircle(
      center: faceCenter.translate(0, -d * 0.04),
      radius: d * _hairRadius,
    );
    canvas.drawArc(capRect, math.pi, math.pi, true, hairPaint);
    if (traits.hairStyle == 2) {
      // Bun on top.
      canvas.drawCircle(Offset(d / 2, d * 0.18), d * 0.1, hairPaint);
    }

    _drawEyes(canvas, d);
    _drawSmile(canvas, d);
  }

  void _drawEyes(Canvas canvas, double d) {
    final ink = Paint()
      ..color = AvatarPalette.outline
      ..strokeCap = StrokeCap.round
      ..strokeWidth = d * _strokeWidth;
    for (final side in const [-1, 1]) {
      final eye = Offset(d / 2 + side * d * _eyeOffsetX, d * _eyeY);
      switch (traits.eyeStyle) {
        case 0:
          canvas.drawCircle(eye, d * _eyeRadius, ink);
        case 1:
          // Happy closed eyes.
          canvas.drawArc(
            Rect.fromCircle(center: eye, radius: d * _eyeRadius * 1.4),
            math.pi,
            math.pi,
            false,
            ink..style = PaintingStyle.stroke,
          );
        default:
          canvas.drawOval(
            Rect.fromCenter(
              center: eye,
              width: d * _eyeRadius * 1.6,
              height: d * _eyeRadius * 2.6,
            ),
            ink..style = PaintingStyle.fill,
          );
      }
    }
  }

  void _drawSmile(Canvas canvas, double d) {
    final width = d * (0.12 + traits.smileWidth * 0.04);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(d / 2, d * _mouthY),
        width: width,
        height: width * 0.7,
      ),
      0,
      math.pi,
      false,
      Paint()
        ..color = AvatarPalette.outline
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = d * _strokeWidth,
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter oldDelegate) =>
      oldDelegate.traits != traits;
}
