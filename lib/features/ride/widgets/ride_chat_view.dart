import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/providers/profile_providers.dart';
import '../data/chat_message.dart';
import '../providers/chat_providers.dart';
import 'chat_composer.dart';
import 'icebreaker_bar.dart';
import 'message_bubble.dart';

/// The open ride room: icebreaker, live messages and the send box.
class RideChatView extends ConsumerWidget {
  const RideChatView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        const IcebreakerBar(),
        const Expanded(child: _MessageList()),
        ChatComposer(
          onSend: (text) =>
              ref.read(pendingMessagesProvider.notifier).send(text),
        ),
      ],
    );
  }
}

class _MessageList extends ConsumerWidget {
  const _MessageList();

  /// A new run starts after this much quiet, even from the same sender.
  static const Duration _runGap = Duration(minutes: 5);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          return const EmptyState(
            icon: Icons.waving_hand_rounded,
            title: 'No messages yet',
            message: 'Say kem cho to the riders on your train!',
          );
        }
        return ListView.builder(
          // Newest at the bottom; new messages don't move what you're reading.
          reverse: true,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.sm,
          ),
          itemCount: messages.length,
          itemBuilder: (_, i) {
            final m = messages[i];
            final older = i + 1 < messages.length ? messages[i + 1] : null;
            final startsGroup =
                older == null ||
                older.userId != m.userId ||
                m.createdAt.difference(older.createdAt) > _runGap;
            final isMine = m.userId == myId;
            return MessageBubble(
              key: ValueKey(m.id),
              message: m,
              isMine: isMine,
              startsGroup: startsGroup,
              onRetry: () =>
                  ref.read(pendingMessagesProvider.notifier).retry(m.id),
              onLongPress: isMine ? null : () => _showActions(context, m),
            );
          },
        );
      },
    );
  }

  void _showActions(BuildContext context, ChatMessage message) {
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
            onTap: () => _comingSoon(sheet, context),
          ),
          ListTile(
            leading: const Icon(Icons.block_rounded),
            title: Text('Block ${message.senderName}'),
            onTap: () => _comingSoon(sheet, context),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  void _comingSoon(BuildContext sheet, BuildContext screen) {
    Navigator.of(sheet).pop();
    showAppSnack(screen, 'Report and block are coming in the next update.');
  }
}
