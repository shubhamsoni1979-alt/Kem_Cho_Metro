import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snack.dart';
import '../../dm/screens/dm_screen.dart';
import '../data/friend_entry.dart';
import '../providers/friend_providers.dart';

/// Avatar and name, then [trailing]. A Row rather than a ListTile, so long
/// names and big text share the width instead of overflowing.
class _RiderLine extends StatelessWidget {
  const _RiderLine({required this.entry, required this.trailing});

  final FriendEntry entry;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.stationTileHeight,
      ),
      child: Row(
        children: [
          AppAvatar(config: entry.rider.avatar),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              entry.rider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ),
    );
  }
}

/// Runs an accept or remove and shows a friendly error if it fails.
Future<void> _act(
  BuildContext context,
  WidgetRef ref,
  FriendEntry entry,
  Future<bool> Function(FriendAction action) run,
) async {
  final provider = friendActionProvider(entry.friendshipId);
  final ok = await run(ref.read(provider.notifier));
  // When it worked the row goes away; nothing more to show.
  if (!ok && context.mounted) {
    showAppSnack(
      context,
      AppFailure.messageOf(ref.read(provider).error),
      isError: true,
    );
  }
}

/// A friend: tap to chat; the menu has Unfriend.
class FriendRow extends ConsumerWidget {
  const FriendRow({super.key, required this.entry});

  final FriendEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = entry.rider.name;
    final busy = ref.watch(
      friendActionProvider(entry.friendshipId).select((s) => s.isLoading),
    );
    return Semantics(
      hint: 'Opens your chat',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DmScreen(friend: entry.rider),
          ),
        ),
        child: _RiderLine(
          entry: entry,
          trailing: busy
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: SizedBox.square(
                    dimension: AppSpacing.progressSize,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSpacing.progressStroke,
                    ),
                  ),
                )
              : PopupMenuButton<void>(
                  tooltip: 'More for $name',
                  icon: const Icon(Icons.more_vert_rounded),
                  itemBuilder: (_) => [
                    PopupMenuItem<void>(
                      onTap: () => _confirmUnfriend(context, ref),
                      child: const Text('Unfriend'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _confirmUnfriend(BuildContext context, WidgetRef ref) async {
    final name = entry.rider.name;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Unfriend $name?'),
        content: const Text(
          'Your chat closes for both of you. You can send a new request later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Unfriend'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    await _act(context, ref, entry, (a) => a.remove());
  }
}

/// A request to me: Accept or Decline.
class IncomingRow extends ConsumerWidget {
  const IncomingRow({super.key, required this.entry});

  final FriendEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(
      friendActionProvider(entry.friendshipId).select((s) => s.isLoading),
    );
    return _RiderLine(
      entry: entry,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Accept',
            expand: false,
            isLoading: busy,
            onPressed: () => _act(context, ref, entry, (a) => a.accept()),
          ),
          IconButton(
            tooltip: 'Decline ${entry.rider.name}',
            onPressed: busy
                ? null
                : () => _act(context, ref, entry, (a) => a.remove()),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

/// My request: Cancel.
class SentRow extends ConsumerWidget {
  const SentRow({super.key, required this.entry});

  final FriendEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(
      friendActionProvider(entry.friendshipId).select((s) => s.isLoading),
    );
    return _RiderLine(
      entry: entry,
      trailing: AppButton(
        label: 'Cancel',
        variant: AppButtonVariant.outlined,
        expand: false,
        isLoading: busy,
        onPressed: () => _act(context, ref, entry, (a) => a.remove()),
      ),
    );
  }
}
