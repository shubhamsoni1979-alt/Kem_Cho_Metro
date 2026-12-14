import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../data/friend_entry.dart';
import '../providers/friend_providers.dart';
import '../widgets/friend_rows.dart';
import '../widgets/requests_badge.dart';

/// Friends, requests to me (with a count) and requests I sent.
class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(friendListsProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Friends'),
          bottom: const TabBar(
            tabs: [
              Tab(child: _TabLabel('Friends')),
              Tab(child: _TabLabel('Requests', badge: RequestsBadge.label())),
              Tab(child: _TabLabel('Sent')),
            ],
          ),
        ),
        body: SafeArea(
          child: lists.when(
            skipLoadingOnRefresh: true,
            loading: () => const LoadingView(message: 'Loading friends...'),
            error: (error, _) => ErrorView(
              title: "Couldn't load friends",
              message: AppFailure.messageOf(error),
              onRetry: () => ref.invalidate(friendEntriesProvider),
            ),
            data: (lists) => TabBarView(
              children: [
                _EntryList(
                  entries: lists.friends,
                  empty: const EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'No friends yet',
                    message:
                        'Check in at a station and add riders you meet there.',
                  ),
                  row: (e) =>
                      FriendRow(key: ValueKey(e.friendshipId), entry: e),
                ),
                _EntryList(
                  entries: lists.incoming,
                  empty: const EmptyState(
                    icon: Icons.mark_email_read_rounded,
                    title: 'No requests',
                    message: 'Friend requests to you show up here.',
                  ),
                  row: (e) =>
                      IncomingRow(key: ValueKey(e.friendshipId), entry: e),
                ),
                _EntryList(
                  entries: lists.sent,
                  empty: const EmptyState(
                    icon: Icons.outgoing_mail,
                    title: 'No sent requests',
                    message: 'Requests you send wait here until answered.',
                  ),
                  row: (e) => SentRow(key: ValueKey(e.friendshipId), entry: e),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tab title that shortens instead of overflowing at big text sizes.
class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text, {this.badge});

  final String text;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (badge != null) ...[const SizedBox(width: AppSpacing.xs), badge],
      ],
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.entries,
    required this.empty,
    required this.row,
  });

  final List<FriendEntry> entries;
  final Widget empty;
  final Widget Function(FriendEntry entry) row;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return empty;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.sm,
      ),
      itemCount: entries.length,
      itemBuilder: (_, i) => row(entries[i]),
    );
  }
}
