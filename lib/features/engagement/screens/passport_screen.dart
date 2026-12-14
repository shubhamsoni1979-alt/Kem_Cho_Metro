import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../home/data/station.dart';
import '../../home/providers/timetable_providers.dart';
import '../providers/engagement_providers.dart';

/// All 18 stations as stamps: in colour with the date for stations I've
/// started a ride from, grey for the rest.
class PassportScreen extends ConsumerWidget {
  const PassportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timetable = ref.watch(timetableProvider);
    final stamps = ref.watch(stampsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Station passport')),
      body: SafeArea(
        child: switch ((timetable, stamps)) {
          (AsyncError(), _) => ErrorView(
            title: "Couldn't load the stations",
            message: 'Please try again.',
            onRetry: () => ref.invalidate(timetableProvider),
          ),
          (_, AsyncError(:final error)) => ErrorView(
            title: "Couldn't load your stamps",
            message: AppFailure.messageOf(error),
            onRetry: () => ref.invalidate(stampsProvider),
          ),
          (AsyncData(value: final t), AsyncData(value: final s)) => _Passport(
            stations: t.stations,
            stamps: s,
          ),
          _ => const LoadingView(message: 'Opening your passport...'),
        },
      ),
    );
  }
}

class _Passport extends StatelessWidget {
  const _Passport({required this.stations, required this.stamps});

  final List<Station> stations;
  final Map<int, DateTime> stamps;

  @override
  Widget build(BuildContext context) {
    final count = stations.where((s) => stamps.containsKey(s.id)).length;
    final total = stations.length;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final tileHeight = MediaQuery.textScalerOf(
      context,
    ).scale(AppSpacing.passportTile);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              label: '$count of $total stations stamped',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$count/$total', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    count == 0
                        ? 'Start a ride at any station to get your first stamp.'
                        : 'Stations you started a ride from.',
                    style: textTheme.bodyMedium?.copyWith(color: colors.muted),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : count / total,
                      minHeight: AppSpacing.sm,
                      color: colors.orange,
                      backgroundColor: colors.card,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisExtent: tileHeight,
            ),
            itemCount: stations.length,
            itemBuilder: (_, i) => _StampTile(
              key: ValueKey(stations[i].id),
              station: stations[i],
              stampedAt: stamps[stations[i].id],
            ),
          ),
        ),
      ],
    );
  }
}

class _StampTile extends StatelessWidget {
  const _StampTile({super.key, required this.station, this.stampedAt});

  final Station station;
  final DateTime? stampedAt;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final at = stampedAt;
    final stamped = at != null;
    return Semantics(
      label: stamped
          ? '${station.name}, stamped ${formatShortDate(at)}'
          : '${station.name}, not stamped yet',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(color: stamped ? colors.orange : colors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: AppSpacing.passportStamp,
                height: AppSpacing.passportStamp,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stamped ? colors.orange : colors.background,
                ),
                child: Icon(
                  stamped ? Icons.verified_rounded : Icons.train_rounded,
                  color: stamped ? colors.onOrange : colors.muted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                station.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textTheme.labelLarge?.copyWith(
                  color: stamped ? colors.text : colors.muted,
                ),
              ),
              Text(
                stamped ? formatShortDate(at) : 'Not yet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: stamped ? colors.orangeText : colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
