import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../checkin/providers/checkin_providers.dart';
import '../../friends/providers/friend_request_providers.dart';
import '../data/map_presence.dart';
import '../providers/map_providers.dart';

/// Lists the riders at my station, live. For other stations only the count
/// is known, so the sheet explains how to see who they are.
Future<void> showWhoIsHere(
  BuildContext context, {
  required int index,
  required String stationName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _WhoIsHereSheet(index: index, stationName: stationName),
  );
}

class _WhoIsHereSheet extends ConsumerWidget {
  const _WhoIsHereSheet({required this.index, required this.stationName});

  final int index;
  final String stationName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presence = ref.watch(mapPresenceProvider);
    final Widget body;
    if (presence.value case final p?) {
      body = _body(p);
    } else if (presence.hasError) {
      body = ErrorView(
        title: "Couldn't load riders",
        message: AppFailure.messageOf(presence.error),
        onRetry: () => ref.invalidate(checkinSnapshotProvider),
      );
    } else {
      body = const LoadingView(message: 'Finding riders...');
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

  Widget _body(MapPresence p) {
    final count = p.countAt(index);
    if (p.myStation != index) {
      return EmptyState(
        icon: Icons.visibility_off_rounded,
        title: count == 1 ? '1 rider here' : '$count riders here',
        message: 'Check in at $stationName to see who they are.',
      );
    }
    final riders = p.ridersHere;
    if (riders.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline_rounded,
        title: 'Just you for now',
        message: 'Other riders will show up here when they check in.',
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      itemCount: riders.length,
      itemBuilder: (_, i) =>
          _RiderRow(key: ValueKey(riders[i].id), rider: riders[i]),
    );
  }
}

class _RiderRow extends StatelessWidget {
  const _RiderRow({super.key, required this.rider});

  final MapRider rider;

  @override
  Widget build(BuildContext context) {
    // A Row rather than a ListTile, so long names and big text share the
    // width instead of overflowing.
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.stationTileHeight,
      ),
      child: Row(
        children: [
          AppAvatar(config: rider.avatar),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              rider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: _AddButton(rider: rider)),
        ],
      ),
    );
  }
}

/// "Add", then "Requested". Friends and incoming requests show a label.
class _AddButton extends ConsumerWidget {
  const _AddButton({required this.rider});

  final MapRider rider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sent = ref.watch(
      sentRequestsProvider.select((s) => s.contains(rider.id)),
    );
    final status = sent ? FriendStatus.requested : rider.friendStatus;
    final muted = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.colors.muted);
    switch (status) {
      case FriendStatus.friends:
        return Text('Friends', style: muted, textAlign: TextAlign.end);
      case FriendStatus.incoming:
        return Text(
          'Wants to be friends',
          style: muted,
          textAlign: TextAlign.end,
        );
      case FriendStatus.requested:
        return const AppButton(
          label: 'Requested',
          variant: AppButtonVariant.outlined,
          expand: false,
          onPressed: null,
        );
      case FriendStatus.none:
        final provider = friendRequestProvider(rider.id);
        final loading = ref.watch(provider.select((s) => s.isLoading));
        return AppButton(
          label: 'Add',
          icon: Icons.person_add_alt_1_rounded,
          expand: false,
          isLoading: loading,
          onPressed: () async {
            final ok = await ref.read(provider.notifier).send();
            if (!ok && context.mounted) {
              showAppSnack(
                context,
                AppFailure.messageOf(ref.read(provider).error),
                isError: true,
              );
            }
          },
        );
    }
  }
}
