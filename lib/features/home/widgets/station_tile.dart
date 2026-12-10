import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/station.dart';
import '../providers/timetable_providers.dart';

/// One stop on the vertical line. Only the old and new selected tiles
/// rebuild when the selection changes.
class StationTile extends ConsumerWidget {
  const StationTile({
    super.key,
    required this.station,
    required this.index,
    required this.count,
  });

  final Station station;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      selectedStationProvider.select((s) => s == index),
    );
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: '${station.name}, station ${index + 1} of $count',
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.card : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: () => ref.read(selectedStationProvider.notifier).select(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.stationTileHeight,
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: AppSpacing.stationRailWidth,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _RailPainter(
                        isFirst: index == 0,
                        isLast: index == count - 1,
                        selected: selected,
                        line: colors.orange,
                        fill: colors.background,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.stationRailWidth + AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    station.name,
                    style: selected
                        ? textTheme.titleMedium
                        : textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The connector line and the station dot.
class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.isFirst,
    required this.isLast,
    required this.selected,
    required this.line,
    required this.fill,
  });

  final bool isFirst;
  final bool isLast;
  final bool selected;
  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final linePaint = Paint()
      ..color = line
      ..strokeWidth = AppSpacing.stationLineWidth;
    canvas.drawLine(
      Offset(center.dx, isFirst ? center.dy : 0),
      Offset(center.dx, isLast ? center.dy : size.height),
      linePaint,
    );
    if (selected) {
      canvas.drawCircle(
        center,
        AppSpacing.stationDotSelected,
        Paint()..color = line,
      );
      canvas.drawCircle(
        center,
        AppSpacing.stationDot / 2,
        Paint()..color = fill,
      );
    } else {
      canvas.drawCircle(center, AppSpacing.stationDot, Paint()..color = fill);
      canvas.drawCircle(
        center,
        AppSpacing.stationDot,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSpacing.stationLineWidth / 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.isFirst != isFirst ||
      old.isLast != isLast ||
      old.selected != selected ||
      old.line != line ||
      old.fill != fill;
}
