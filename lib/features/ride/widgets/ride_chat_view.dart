import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/providers/profile_providers.dart';
import '../../home/providers/timetable_providers.dart';
import '../../safety/widgets/report_sheet.dart';
import '../data/chat_message.dart';
import '../providers/chat_providers.dart';
import 'chat_composer.dart';
import 'chat_message_row.dart';
import 'icebreaker_bar.dart';

/// The open ride room: icebreaker, live messages and the input bar.
class RideChatView extends ConsumerWidget {
  const RideChatView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider.select((p) => p.value?.avatar));
    final isNew = ref.watch(
      myProfileProvider.select(
        (p) => p.value?.isNewAt(ref.read(clockProvider)()) ?? true,
      ),
    );
    final sender = ref.read(pendingMessagesProvider.notifier);
    return Column(
      children: [
        const IcebreakerBar(),
        const Expanded(child: _MessageList()),
        ChatComposer(
          myAvatar: me,
          onSend: sender.send,
          onSticker: sender.sendSticker,
          validate: (text) => messageProblem(text, isNewAccount: isNew),
        ),
      ],
    );
  }
}

class _MessageList extends ConsumerStatefulWidget {
  const _MessageList();

  @override
  ConsumerState<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends ConsumerState<_MessageList> {
  /// A new run starts after this much quiet, even from the same sender.
  static const Duration _runGap = Duration(minutes: 5);

  final ScrollController _scroll = ScrollController();
  final Key _centerKey = UniqueKey();

  /// Messages that arrived while I was scrolled up.
  int _unseen = 0;

  /// The newest message when the room opened. Messages newer than it are
  /// laid out below it (a sliver before the scroll view's center), so new
  /// arrivals never push what I'm reading.
  String? _anchorId;

  /// Distance from the newest message, in pixels.
  double get _fromBottom => _scroll.hasClients
      ? _scroll.offset - _scroll.position.minScrollExtent
      : 0;

  bool get _nearBottom => _fromBottom <= AppSpacing.nearBottom;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_unseen > 0 && _nearBottom) setState(() => _unseen = 0);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.minScrollExtent,
      duration: kThemeAnimationDuration,
      curve: Curves.easeOut,
    );
  }

  void _onNewest(ChatMessage? before, ChatMessage? after) {
    if (after == null || before == null || before.id == after.id) return;
    final mine = after.userId == ref.read(myProfileProvider).value?.id;
    if (mine || _nearBottom) {
      // Follow the conversation, or my own message.
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    } else {
      setState(() => _unseen++);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ChatMessage?>(
      chatListProvider.select((v) => v.value?.firstOrNull),
      (before, after) => _onNewest(before, after),
    );
    final list = ref.watch(chatListProvider);
    final myId = ref.watch(myProfileProvider.select((p) => p.value?.id));
    return list.when(
      skipLoadingOnRefresh: true,
      loading: () => const LoadingView(message: 'Joining the ride room...'),
      error: (error, _) => ErrorView(
        title: "Couldn't load messages",
        message: AppFailure.messageOf(error),
        onRetry: () => ref.invalidate(roomMessagesProvider),
      ),
      data: (messages) {
        if (messages.isEmpty) {
          _anchorId = null;
          return const EmptyState(
            icon: Icons.waving_hand_rounded,
            title: 'No messages yet',
            message: 'Say kem cho to the riders on your train!',
          );
        }
        // Newest first. Everything from the anchor back is "settled"; what
        // came after it is "newer".
        var anchor = messages.indexWhere((m) => m.id == _anchorId);
        if (anchor < 0) {
          anchor = 0;
          _anchorId = messages.first.id;
        }

        Widget row(int i) {
          final m = messages[i];
          final older = i + 1 < messages.length ? messages[i + 1] : null;
          final startsGroup =
              older == null ||
              older.userId != m.userId ||
              m.createdAt.difference(older.createdAt) > _runGap;
          final isMine = m.userId == myId;
          return ChatMessageRow(
            key: ValueKey(m.id),
            message: m,
            isMine: isMine,
            startsGroup: startsGroup,
            onRetry: () =>
                ref.read(pendingMessagesProvider.notifier).retry(m.id),
            onLongPress: isMine ? null : () => _showActions(m),
          );
        }

        const sidePadding = EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
        );
        return Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              // Newest at the bottom.
              reverse: true,
              center: _centerKey,
              slivers: [
                // Newer than the anchor, oldest first, growing downwards.
                SliverPadding(
                  padding: sidePadding.copyWith(bottom: AppSpacing.sm),
                  sliver: SliverList.builder(
                    itemCount: anchor,
                    itemBuilder: (_, j) => row(anchor - 1 - j),
                  ),
                ),
                // The anchor and older, newest first, growing upwards.
                SliverPadding(
                  key: _centerKey,
                  padding: sidePadding.copyWith(top: AppSpacing.sm),
                  sliver: SliverList.builder(
                    itemCount: messages.length - anchor,
                    itemBuilder: (_, j) => row(anchor + j),
                  ),
                ),
              ],
            ),
            if (_unseen > 0)
              Positioned(
                bottom: AppSpacing.sm,
                left: 0,
                right: 0,
                child: Center(
                  child: _NewMessagesButton(
                    count: _unseen,
                    onPressed: _toBottom,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _showActions(ChatMessage message) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.flag_rounded),
            title: Text('Report ${message.senderName}'),
            onTap: () {
              Navigator.of(sheet).pop();
              showReportSheet(
                context,
                targetUserId: message.userId,
                targetName: message.senderName,
                messageId: message.id,
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.block_rounded),
            title: Text('Block ${message.senderName}'),
            onTap: () {
              Navigator.of(sheet).pop();
              confirmAndBlock(
                context,
                ref,
                userId: message.userId,
                name: message.senderName,
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _NewMessagesButton extends StatelessWidget {
  const _NewMessagesButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: colors.orange,
        foregroundColor: colors.onOrange,
        minimumSize: const Size(0, AppSpacing.minTouchTarget),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.arrow_downward_rounded),
      label: Text(count == 1 ? '1 new message' : '$count new messages'),
    );
  }
}
