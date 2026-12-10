import 'dart:collection';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/avatar_config.dart';
import '../../theme/app_colors.dart';

/// Full-body poses.
enum AvatarPose { stand, wave, walk }

/// Width of a full-body avatar as a fraction of its height.
const double avatarBodyAspect = 0.62;

/// Keeps at most [_maxEntries] painters, so the same config in a list reuses
/// one painter and Flutter skips repainting it.
class _PainterCache<K, V> {
  static const int _maxEntries = 120;
  final LinkedHashMap<K, V> _map = LinkedHashMap<K, V>();

  V get(K key, V Function() create) {
    final existing = _map.remove(key);
    final value = existing ?? create();
    _map[key] = value; // Move to the most-recent end.
    if (_map.length > _maxEntries) _map.remove(_map.keys.first);
    return value;
  }
}

final _bustCache = _PainterCache<AvatarConfig, AvatarBustPainter>();
final _bodyCache =
    _PainterCache<(AvatarConfig, AvatarPose), AvatarBodyPainter>();

/// Original cartoon artwork. All sizes are fractions of the head radius
/// [r], so the art scales cleanly.
abstract final class _Art {
  static Color skin(AvatarConfig c) => AvatarPalette.skinTones[c.skin];
  static Color hair(AvatarConfig c) => AvatarPalette.hair[c.hairColor];
  static Color outfit(AvatarConfig c) => AvatarPalette.outfits[c.outfit];

  /// Long hair hangs behind the face, so it is drawn first.
  static void hairBack(Canvas canvas, Offset c, double r, AvatarConfig cfg) {
    if (cfg.hairStyle != 1) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          c.dx - r * 1.12,
          c.dy - r * 0.9,
          c.dx + r * 1.12,
          c.dy + r * 1.35,
        ),
        Radius.circular(r * 0.6),
      ),
      Paint()..color = hair(cfg),
    );
  }

  static void head(Canvas canvas, Offset c, double r, AvatarConfig cfg) {
    final hairPaint = Paint()..color = hair(cfg);

    // Ears, then face.
    final skinPaint = Paint()..color = skin(cfg);
    canvas.drawCircle(c.translate(-r * 0.95, r * 0.08), r * 0.2, skinPaint);
    canvas.drawCircle(c.translate(r * 0.95, r * 0.08), r * 0.2, skinPaint);
    canvas.drawCircle(c, r, skinPaint);

    // Hair cap and fringe.
    canvas.drawArc(
      Rect.fromCircle(center: c.translate(0, -r * 0.1), radius: r * 1.06),
      math.pi,
      math.pi,
      true,
      hairPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(r * 0.25, -r * 0.28),
        width: r * 1.1,
        height: r * 0.45,
      ),
      hairPaint,
    );
    if (cfg.hairStyle == 2) {
      canvas.drawCircle(c.translate(0, -r * 1.2), r * 0.4, hairPaint);
    }

    face(canvas, c, r, cfg.mood);
  }

  static void face(Canvas canvas, Offset c, double r, int mood) {
    final ink = Paint()..color = AvatarPalette.outline;
    final eyeRadius = r * (mood == 2 ? 0.14 : 0.11);
    for (final side in const [-1.0, 1.0]) {
      final eye = c.translate(side * r * 0.38, r * 0.12);
      canvas.drawCircle(eye, eyeRadius, ink);
      if (mood == 2) {
        canvas.drawCircle(
          eye.translate(-eyeRadius * 0.3, -eyeRadius * 0.35),
          eyeRadius * 0.35,
          Paint()..color = AvatarPalette.detailLight,
        );
      }
      if (mood == 0) {
        canvas.drawCircle(
          c.translate(side * r * 0.58, r * 0.42),
          r * 0.14,
          Paint()..color = AvatarPalette.cheek,
        );
      }
    }

    final mouthCenter = c.translate(0, r * 0.48);
    final stroke = Paint()
      ..color = AvatarPalette.outline
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.09;
    switch (mood) {
      case 0: // Happy smile.
        canvas.drawArc(
          Rect.fromCenter(center: mouthCenter, width: r * 0.6, height: r * 0.4),
          0,
          math.pi,
          false,
          stroke,
        );
      case 1: // Chill: small flat mouth.
        canvas.drawLine(
          mouthCenter.translate(-r * 0.18, r * 0.06),
          mouthCenter.translate(r * 0.18, r * 0.06),
          stroke,
        );
      default: // Excited: open mouth.
        canvas.drawArc(
          Rect.fromCenter(
            center: mouthCenter,
            width: r * 0.55,
            height: r * 0.5,
          ),
          0,
          math.pi,
          true,
          Paint()..color = AvatarPalette.mouth,
        );
    }
  }

  /// A small detail so outfits differ by more than colour.
  static void outfitDetail(
    Canvas canvas,
    Rect torso,
    double r,
    AvatarConfig cfg,
  ) {
    final light = Paint()
      ..color = AvatarPalette.detailLight
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.1;
    final top = torso.top;
    final cx = torso.center.dx;
    switch (cfg.outfit) {
      case 1: // Hoodie strings.
        canvas.drawLine(
          Offset(cx - r * 0.2, top + r * 0.1),
          Offset(cx - r * 0.2, top + r * 0.6),
          light,
        );
        canvas.drawLine(
          Offset(cx + r * 0.2, top + r * 0.1),
          Offset(cx + r * 0.2, top + r * 0.6),
          light,
        );
      case 2: // V collar.
        canvas.drawPath(
          Path()
            ..moveTo(cx - r * 0.3, top)
            ..lineTo(cx, top + r * 0.45)
            ..lineTo(cx + r * 0.3, top),
          light,
        );
      case 3: // Stripe.
        canvas.drawRect(
          Rect.fromLTRB(torso.left, top + r * 0.55, torso.right, top + r * 0.8),
          Paint()..color = AvatarPalette.detailLight,
        );
      case 4: // Open jacket.
        canvas.drawLine(
          Offset(cx, top + r * 0.05),
          Offset(cx, torso.bottom),
          light..color = AvatarPalette.detailDark,
        );
      default: // Plain tee.
        break;
    }
  }
}

/// Head-and-shoulders avatar in a coloured circle.
class AvatarBustPainter extends CustomPainter {
  AvatarBustPainter._(this.config);

  factory AvatarBustPainter.of(AvatarConfig config) =>
      _bustCache.get(config, () => AvatarBustPainter._(config));

  final AvatarConfig config;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.shortestSide;
    final center = Offset(d / 2, d / 2);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: d / 2)),
    );
    canvas.drawCircle(
      center,
      d / 2,
      Paint()..color = AvatarPalette.backgrounds[config.background],
    );

    final r = d * 0.22;
    final headCenter = Offset(d / 2, d * 0.45);

    _Art.hairBack(canvas, headCenter, r, config);

    // Shoulders run off the bottom of the circle.
    final torso = Rect.fromLTRB(d * 0.14, d * 0.76, d * 0.86, d * 1.3);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(d / 2, d * 0.72),
        width: r * 0.6,
        height: r * 0.6,
      ),
      Paint()..color = _Art.skin(config),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(torso, Radius.circular(d * 0.2)),
      Paint()..color = _Art.outfit(config),
    );
    _Art.outfitDetail(canvas, torso, r, config);

    _Art.head(canvas, headCenter, r, config);
  }

  @override
  bool shouldRepaint(AvatarBustPainter oldDelegate) =>
      oldDelegate.config != config;
}

/// Full-body avatar standing on a soft ground shadow.
class AvatarBodyPainter extends CustomPainter {
  AvatarBodyPainter._(this.config, this.pose);

  factory AvatarBodyPainter.of(AvatarConfig config, AvatarPose pose) =>
      _bodyCache.get((config, pose), () => AvatarBodyPainter._(config, pose));

  final AvatarConfig config;
  final AvatarPose pose;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final cx = size.width / 2;
    final r = h * 0.14;
    final headCenter = Offset(cx, h * 0.23);

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.955),
        width: size.width * 0.7,
        height: h * 0.06,
      ),
      Paint()
        ..color = AvatarPalette.groundShadow
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.012),
    );

    _legs(canvas, cx, h);
    _Art.hairBack(canvas, headCenter, r, config);

    // Neck and torso.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, h * 0.37),
        width: r * 0.55,
        height: h * 0.06,
      ),
      Paint()..color = _Art.skin(config),
    );
    final torso = Rect.fromLTRB(
      cx - h * 0.15,
      h * 0.385,
      cx + h * 0.15,
      h * 0.66,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(torso, Radius.circular(h * 0.07)),
      Paint()..color = _Art.outfit(config),
    );
    _Art.outfitDetail(canvas, torso, r, config);

    _arms(canvas, cx, h);
    _Art.head(canvas, headCenter, r, config);
  }

  void _legs(Canvas canvas, double cx, double h) {
    final legPaint = Paint()
      ..color = AvatarPalette.pants
      ..strokeCap = StrokeCap.round
      ..strokeWidth = h * 0.085;
    final shoePaint = Paint()..color = AvatarPalette.shoes;
    final hipY = h * 0.63;
    final footY = h * 0.9;
    final spread = pose == AvatarPose.walk ? h * 0.1 : h * 0.055;
    for (final side in const [-1.0, 1.0]) {
      final hip = Offset(cx + side * h * 0.055, hipY);
      final foot = Offset(cx + side * spread, footY);
      canvas.drawLine(hip, foot, legPaint);
      canvas.drawOval(
        Rect.fromCenter(
          center: foot.translate(side * h * 0.015, h * 0.03),
          width: h * 0.1,
          height: h * 0.05,
        ),
        shoePaint,
      );
    }
  }

  void _arms(Canvas canvas, double cx, double h) {
    final sleeve = Paint()
      ..color = _Art.outfit(config)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = h * 0.07;
    final hand = Paint()..color = _Art.skin(config);
    final shoulderY = h * 0.42;
    final (Offset left, Offset right) = switch (pose) {
      AvatarPose.stand => (
        Offset(cx - h * 0.2, h * 0.62),
        Offset(cx + h * 0.2, h * 0.62),
      ),
      AvatarPose.wave => (
        Offset(cx - h * 0.2, h * 0.62),
        Offset(cx + h * 0.27, h * 0.2),
      ),
      AvatarPose.walk => (
        Offset(cx - h * 0.24, h * 0.58),
        Offset(cx + h * 0.16, h * 0.64),
      ),
    };
    for (final (shoulderX, handAt) in [
      (cx - h * 0.13, left),
      (cx + h * 0.13, right),
    ]) {
      canvas.drawLine(Offset(shoulderX, shoulderY), handAt, sleeve);
      canvas.drawCircle(handAt, h * 0.04, hand);
    }
  }

  @override
  bool shouldRepaint(AvatarBodyPainter oldDelegate) =>
      oldDelegate.config != config || oldDelegate.pose != pose;
}
