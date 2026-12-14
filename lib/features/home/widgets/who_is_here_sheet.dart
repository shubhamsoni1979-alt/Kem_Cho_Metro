import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/map_presence.dart';

/// Lists the riders at my station. For other stations only the count is
/// known, so the sheet explains how to see who they are.
Future<void> showWhoIsHere(
  BuildContext context, {
  required String stationName,
  required int count,
  required List<MapRider>? riders,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) =>
        _WhoIsHereSheet(stationName: stationName, count: count, riders: riders),
  );
}

class _WhoIsHereSheet extends StatelessWidget {
  const _WhoIsHereSheet({
    required this.stationName,
    required this.count,
    required this.riders,
  });

  final String stationName;
  final int count;

  /// Null when I'm not checked in at this station.
  final List<MapRider>? riders;

  @override
  Widget build(BuildContext context) {
    final list = riders;
    final Widget body;
    if (list == null) {
      body = EmptyState(
        icon: Icons.visibility_off_rounded,
        title: '$count riders here',
        message: 'Check in at $stationName to see who they are.',
      );
    } else if (list.isEmpty) {
      body = const EmptyState(
        icon: Icons.people_outline_rounded,
        title: 'Just you for now',
        message: 'Other riders will show up here when they check in.',
      );
    } else {
      body = ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) => ListTile(
          key: ValueKey(list[i].id),
          contentPadding: EdgeInsets.zero,
          leading: AppAvatar(config: list[i].avatar),
          title: Text(list[i].name),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Text(
            "Who's here at $stationName",
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Flexible(child: body),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
