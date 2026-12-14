import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'map_geometry.dart';

/// The static street layer: background, streets, parks, the river and the
/// metro line with its casing. Painted once; repaints only if the theme or
/// map size changes.
class MapBackgroundPainter extends CustomPainter {
  const MapBackgroundPainter({required this.geometry, required this.colors});

  final MapGeometry geometry;
  final AppColors colors;

  /// Index of the station just west of the Sabarmati river (Old High
  /// Court); the river is drawn between it and the next station.
  static const int _riverWestStation = 7;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.mapBg);
    _streets(canvas, size);
    _parks(canvas, size);
    _river(canvas, size);
    _metroLine(canvas);
  }

  void _streets(Canvas canvas, Size size) {
    final thin = Paint()
      ..color = colors.road
      ..strokeWidth = AppSpacing.mapRoadThin;
    for (
      var x = AppSpacing.mapStreetGap / 2;
      x < size.width;
      x += AppSpacing.mapStreetGap
    ) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), thin);
    }
    for (
      var y = AppSpacing.mapStreetGap / 2;
      y < size.height;
      y += AppSpacing.mapStreetGap
    ) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), thin);
    }

    final thick = Paint()
      ..color = colors.road
      ..strokeWidth = AppSpacing.mapRoadThick
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    // A ring road and two arterial roads, in fractions of the map size.
    canvas.drawLine(Offset(0, h * 0.22), Offset(w, h * 0.3), thick);
    canvas.drawLine(Offset(w * 0.2, 0), Offset(w * 0.26, h), thick);
    canvas.drawLine(Offset(w * 0.72, 0), Offset(w * 0.64, h), thick);
  }

  void _parks(Canvas canvas, Size size) {
    final park = Paint()..color = colors.park;
    const radius = Radius.circular(AppSpacing.radiusMd);
    for (final rect in [
      Rect.fromLTWH(
        size.width * 0.06,
        size.height * 0.05,
        size.width * 0.1,
        size.height * 0.14,
      ),
      Rect.fromLTWH(
        size.width * 0.55,
        size.height * 0.82,
        size.width * 0.08,
        size.height * 0.13,
      ),
      Rect.fromLTWH(
        size.width * 0.82,
        size.height * 0.06,
        size.width * 0.1,
        size.height * 0.12,
      ),
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), park);
    }
  }

  void _river(Canvas canvas, Size size) {
    if (geometry.stationCount <= _riverWestStation + 1) return;
    final x =
        (geometry.station(_riverWestStation).dx +
            geometry.station(_riverWestStation + 1).dx) /
        2;
    const bend = AppSpacing.mapStreetGap / 2;
    final path = Path()
      ..moveTo(x - bend, 0)
      ..cubicTo(
        x + bend,
        size.height * 0.3,
        x - bend,
        size.height * 0.6,
        x + bend / 2,
        size.height,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = colors.water
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSpacing.mapRiver
        ..strokeCap = StrokeCap.round,
    );
  }

  void _metroLine(Canvas canvas) {
    final points = geometry.stations;
    if (points.length < 2) return;
    // Catmull-Rom curve: smooth and passes exactly through every station.
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i == 0 ? 0 : i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[i + 2 < points.length ? i + 2 : i + 1];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }

    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(path, stroke(colors.background, AppSpacing.mapLineCasing))
      ..drawPath(path, stroke(colors.orange, AppSpacing.mapLine));
  }

  @override
  bool shouldRepaint(MapBackgroundPainter old) =>
      old.geometry != geometry || old.colors != colors;
}
