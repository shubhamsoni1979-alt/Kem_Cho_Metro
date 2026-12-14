import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_avatar_body.dart';
import '../../data/map_presence.dart';
import '../../data/station.dart';
import '../../providers/map_providers.dart';
import '../../providers/timetable_providers.dart';
import 'map_background_painter.dart';
import 'map_geometry.dart';

/// Schematic street map of the line. Layers, bottom to top:
/// 1. static streets and line (painted once, RepaintBoundary),
/// 2. glows and avatars (rebuild only when presence changes),
/// 3. tappable station dots (each rebuilds only when its selection changes).
/// The map scrolls sideways so every dot keeps a 48px touch target.
class MapView extends StatefulWidget {
  const MapView({super.key, required this.stations});

  final List<Station> stations;

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  /// Starts scrolled so the selected station is in view.
  ScrollController _controllerFor(MapGeometry geometry, double viewport) {
    return _scroll ??= ScrollController(
      initialScrollOffset: _initialOffset(geometry, viewport),
    );
  }

  double _initialOffset(MapGeometry geometry, double viewport) {
    final container = ProviderScope.containerOf(context, listen: false);
    final selected = container.read(selectedStationProvider);
    final max = geometry.size.width - viewport;
    if (max <= 0) return 0;
    return (geometry.station(selected).dx - viewport / 2).clamp(0, max);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = MapGeometry(
          viewportWidth: constraints.maxWidth,
          stationCount: widget.stations.length,
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: SizedBox(
            height: AppSpacing.mapHeight,
            child: SingleChildScrollView(
              controller: _controllerFor(geometry, constraints.maxWidth),
              scrollDirection: Axis.horizontal,
              child: SizedBox.fromSize(
                size: geometry.size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: MapBackgroundPainter(
                            geometry: geometry,
                            colors: context.colors,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: _PresenceLayer(
                        geometry: geometry,
                        stations: widget.stations,
                      ),
                    ),
                    for (var i = 0; i < widget.stations.length; i++)
                      _StationDot(
                        key: ValueKey(widget.stations[i].id),
                        index: i,
                        name: widget.stations[i].name,
                        at: geometry.station(i),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Glows under busy stations, friends, and the group at my station.
class _PresenceLayer extends ConsumerWidget {
  const _PresenceLayer({required this.geometry, required this.stations});

  final MapGeometry geometry;
  final List<Station> stations;

  /// From this many riders a station glows warm; below it, cool.
  static const int _warmFrom = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presence = ref.watch(mapPresenceProvider).value ?? MapPresence.empty;
    final colors = context.colors;
    final myStation = presence.myStation;
    final me = presence.me;
    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final MapEntry(key: station, value: count)
              in presence.countsByStation.entries)
            if (count > 0 && station < stations.length)
              _Glow(
                at: geometry.station(station),
                color: count >= _warmFrom ? colors.orange : colors.sky,
              ),
          for (final (i, friend) in presence.friends.indexed)
            if (friend.station != myStation && friend.station < stations.length)
              _Pin(
                at: geometry.station(friend.station),
                // Spread friends at the same station a little apart.
                dx: (i % 3 - 1) * AppSpacing.avatarBodyFriend * 0.4,
                chip: friend.rider.name,
                child: AppAvatarBody(
                  config: friend.rider.avatar,
                  size: AppSpacing.avatarBodyFriend,
                  pose: AvatarPose.walk,
                  semanticLabel: '${friend.rider.name}, friend',
                ),
              ),
          if (me != null && myStation != null && myStation < stations.length)
            _Pin(
              at: geometry.station(myStation),
              chip:
                  '${stations[myStation].name} · '
                  '${ridersLabel(presence.countAt(myStation))}',
              mapWidth: geometry.size.width,
              child: _RiderGroup(me: me, others: presence.ridersHere),
            ),
        ],
      ),
    );
  }
}

/// Soft radial glow under a station.
class _Glow extends StatelessWidget {
  const _Glow({required this.at, required this.color});

  final Offset at;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const size = AppSpacing.mapGlow;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.55),
                color.withValues(alpha: 0.18),
                color.withValues(alpha: 0),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// Places [child] so its feet stand on [at], with a name chip on top.
class _Pin extends StatelessWidget {
  const _Pin({
    required this.at,
    required this.chip,
    required this.child,
    this.dx = 0,
    this.mapWidth,
  });

  final Offset at;
  final String chip;
  final Widget child;
  final double dx;

  /// When set, the pin is nudged to stay inside the map horizontally.
  final double? mapWidth;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      top: 0,
      child: CustomSingleChildLayout(
        delegate: _FeetOnPointDelegate(
          point: at.translate(dx, 0),
          mapWidth: mapWidth,
        ),
        child: IgnorePointer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [_NameChip(chip), child],
          ),
        ),
      ),
    );
  }
}

/// Centres the child horizontally on the point with its bottom on it.
class _FeetOnPointDelegate extends SingleChildLayoutDelegate {
  const _FeetOnPointDelegate({required this.point, this.mapWidth});

  final Offset point;
  final double? mapWidth;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  Size getSize(BoxConstraints constraints) => Size.zero;

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var left = point.dx - childSize.width / 2;
    final width = mapWidth;
    if (width != null) left = left.clamp(0, width - childSize.width);
    return Offset(left, point.dy - childSize.height);
  }

  @override
  bool shouldRelayout(_FeetOnPointDelegate old) =>
      old.point != point || old.mapWidth != mapWidth;
}

/// Me (78px) and the others at my station (64px), overlapping by 12px.
class _RiderGroup extends StatelessWidget {
  const _RiderGroup({required this.me, required this.others});

  final MapRider me;
  final List<MapRider> others;

  /// More than this many others are summarised by the chip count.
  static const int _maxShown = 3;

  @override
  Widget build(BuildContext context) {
    const meWidth = AppSpacing.avatarBodyMe * avatarBodyAspect;
    const otherWidth = AppSpacing.avatarBodyOther * avatarBodyAspect;
    const step = otherWidth - AppSpacing.avatarGroupOverlap;
    final shown = others.take(_maxShown).toList();
    final width = meWidth + (shown.isEmpty ? 0 : shown.length * step);
    return SizedBox(
      width: width,
      height: AppSpacing.avatarBodyMe,
      child: Stack(
        children: [
          for (final (i, rider) in shown.indexed)
            Positioned(
              left: meWidth - AppSpacing.avatarGroupOverlap + i * step,
              bottom: 0,
              child: AppAvatarBody(
                config: rider.avatar,
                size: AppSpacing.avatarBodyOther,
                semanticLabel: rider.name,
              ),
            ),
          Positioned(
            left: 0,
            bottom: 0,
            child: AppAvatarBody(
              config: me.avatar,
              size: AppSpacing.avatarBodyMe,
              pose: AvatarPose.wave,
              semanticLabel: 'You',
            ),
          ),
        ],
      ),
    );
  }
}

class _NameChip extends StatelessWidget {
  const _NameChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        boxShadow: [BoxShadow(color: colors.shadow, blurRadius: AppSpacing.sm)],
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.text,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A tappable station dot (16px, 20px when selected) inside a 48px target.
class _StationDot extends ConsumerWidget {
  const _StationDot({
    super.key,
    required this.index,
    required this.name,
    required this.at,
  });

  final int index;
  final String name;
  final Offset at;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      selectedStationProvider.select((s) => s == index),
    );
    final count = selected
        ? ref.watch(
            mapPresenceProvider.select((p) => p.value?.countAt(index) ?? 0),
          )
        : 0;
    final colors = context.colors;
    const target = AppSpacing.minTouchTarget;
    final dot = selected ? AppSpacing.mapDotSelected : AppSpacing.mapDot;
    return Positioned(
      left: at.dx - target / 2,
      top: at.dy - target / 2,
      width: target,
      height: target,
      child: Semantics(
        button: true,
        selected: selected,
        label: count > 0
            ? '$name station, ${ridersLabel(count)}'
            : '$name station',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => ref.read(selectedStationProvider.notifier).select(index),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: AnimatedContainer(
                  duration: kThemeAnimationDuration,
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? colors.orange : colors.background,
                    border: Border.all(
                      color: selected ? colors.background : colors.orange,
                      width: AppSpacing.mapDotBorder,
                    ),
                  ),
                ),
              ),
              if (count > 0)
                Positioned(right: 0, top: 0, child: _CountBadge(count: count)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Active riders at the selected station, on its dot.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minWidth: AppSpacing.mapBadge),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.text,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: colors.background),
      ),
    );
  }
}
