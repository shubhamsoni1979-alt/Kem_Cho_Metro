import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';

/// Where things sit on the schematic map. Station positions come from the
/// station index, so the line winds across the map in a gentle wave.
@immutable
class MapGeometry {
  MapGeometry({required double viewportWidth, required this.stationCount})
    : size = Size(
        math.max(
          viewportWidth,
          (stationCount - 1) * AppSpacing.mapStationSpacing +
              AppSpacing.mapEdge * 2,
        ),
        AppSpacing.mapHeight,
      );

  final Size size;
  final int stationCount;

  // The line's vertical band and wave, as fractions of the map height.
  static const double _midY = 0.6;
  static const double _waveY = 0.18;
  static const double _waves = 1.15;

  Offset station(int index) {
    final t = stationCount == 1 ? 0.0 : index / (stationCount - 1);
    final x = AppSpacing.mapEdge + t * (size.width - AppSpacing.mapEdge * 2);
    final y =
        size.height * (_midY + _waveY * math.sin(t * math.pi * 2 * _waves));
    return Offset(x, y);
  }

  late final List<Offset> stations = List.unmodifiable([
    for (var i = 0; i < stationCount; i++) station(i),
  ]);

  @override
  bool operator ==(Object other) =>
      other is MapGeometry &&
      other.size == size &&
      other.stationCount == stationCount;

  @override
  int get hashCode => Object.hash(size, stationCount);
}
