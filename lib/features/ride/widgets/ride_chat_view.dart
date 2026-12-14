import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/providers/profile_providers.dart';
import '../../home/providers/timetable_providers.dart';
import '../../safety/widgets/report_sheet.dart';
import '../providers/chat_providers.dart';
import 'chat_composer.dart';
import 'chat_message_list.dart';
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

class _MessageList extends ConsumerWidget {
  const _MessageList();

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
        return ChatMessageList(
          messages: messages,
          myId: myId,
          onRetry: ref.read(pendingMessagesProvider.notifier).retry,
          onLongPress: (m) => showRiderActions(
            context,
            ref,
            userId: m.userId,
            name: m.senderName,
            messageId: m.id,
          ),
        );
      },
    );
  }
}
