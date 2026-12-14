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
import '../../auth/providers/profile_providers.dart';
import '../../game/providers/game_providers.dart';
import '../../game/screens/game_screen.dart';
import '../../home/data/map_presence.dart';
import '../../home/providers/timetable_providers.dart';
import '../../ride/providers/chat_providers.dart';
import '../../ride/widgets/chat_composer.dart';
import '../../ride/widgets/chat_message_list.dart';
import '../../safety/providers/safety_providers.dart';
import '../../safety/widgets/report_sheet.dart';
import '../providers/dm_providers.dart';

/// A private chat with one friend, in the ride room's look.
class DmScreen extends ConsumerWidget {
  const DmScreen({super.key, required this.friend});

  final MapRider friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked = ref.watch(
      blockedUsersProvider.select((v) => v.value?.contains(friend.id) ?? false),
    );
    void soon(String what) => showAppSnack(context, '$what is coming soon.');
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            AppAvatar(config: friend.avatar, size: AppAvatarSize.small),
            const SizedBox(width: AppSpacing.sm),
            Flexible(child: Text(friend.name, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          if (!blocked)
            IconButton(
              tooltip: 'Play tic-tac-toe with ${friend.name}',
              icon: const Icon(Icons.grid_3x3_rounded),
              onPressed: () => _play(context),
            ),
          IconButton(
            tooltip: 'Voice call',
            onPressed: () => soon('Calling'),
            icon: const Icon(Icons.call_rounded),
          ),
          IconButton(
            tooltip: 'Video call',
            onPressed: () => soon('Video calling'),
            icon: const Icon(Icons.videocam_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: blocked
            ? Column(
                children: [
                  Expanded(
                    child: EmptyState(
                      icon: Icons.block_rounded,
                      title: 'You blocked ${friend.name}',
                      message: "You can't message each other.",
                    ),
                  ),
                  ChatComposer(enabled: false, onSend: (_) async => false),
                ],
              )
            : Column(
                children: [
                  _GameInvite(friend: friend, onPlay: () => _play(context)),
                  Expanded(child: _Thread(friend: friend)),
                ],
              ),
      ),
    );
  }

  void _play(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => GameScreen(friend: friend)));
}

/// "kinjal wants to play tic-tac-toe" with a Play button, while they wait.
class _GameInvite extends ConsumerWidget {
  const _GameInvite({required this.friend, required this.onPlay});

  final MapRider friend;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(hasGameInviteProvider(friend.id))) {
      return const SizedBox.shrink();
    }
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      child: Material(
        color: colors.card,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(Icons.grid_3x3_rounded, color: colors.orange),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${friend.name} wants to play tic-tac-toe',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton(label: 'Play', expand: false, onPressed: onPlay),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thread extends ConsumerWidget {
  const _Thread({required this.friend});

  final MapRider friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = dmThreadProvider(friend);
    final thread = ref.watch(provider);
    return thread.when(
      skipLoadingOnRefresh: true,
      loading: () => const LoadingView(message: 'Opening chat...'),
      error: (error, _) => ErrorView(
        title: "Couldn't load messages",
        message: AppFailure.messageOf(error),
        onRetry: () => ref.invalidate(provider),
      ),
      data: (state) {
        final notifier = ref.read(provider.notifier);
        final me = ref.watch(myProfileProvider.select((p) => p.value));
        final isNew = me?.isNewAt(ref.read(clockProvider)()) ?? true;
        return Column(
          children: [
            Expanded(
              child: state.messages.isEmpty
                  ? EmptyState(
                      icon: Icons.waving_hand_rounded,
                      title: 'Say kem cho to ${friend.name}',
                      message: 'Only the two of you can see this chat.',
                    )
                  : ChatMessageList(
                      messages: state.messages,
                      myId: me?.id,
                      onRetry: notifier.retry,
                      onNearTop: notifier.loadOlder,
                      onLongPress: (_) => showRiderActions(
                        context,
                        ref,
                        userId: friend.id,
                        name: friend.name,
                      ),
                      top: _OlderSlot(
                        state: state,
                        onRetry: notifier.retryOlder,
                      ),
                    ),
            ),
            ChatComposer(
              myAvatar: me?.avatar,
              maxLength: DmThread.maxLength,
              onSend: notifier.send,
              onSticker: notifier.sendSticker,
              validate: (text) => messageProblem(text, isNewAccount: isNew),
            ),
          ],
        );
      },
    );
  }
}

/// Above the oldest message: a spinner while older ones load, or Retry.
class _OlderSlot extends StatelessWidget {
  const _OlderSlot({required this.state, required this.onRetry});

  final DmThreadState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.olderFailed) {
      return Center(
        child: TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text("Couldn't load older messages. Retry"),
        ),
      );
    }
    if (!state.loadingOlder) return const SizedBox.shrink();
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Center(
        child: SizedBox.square(
          dimension: AppSpacing.progressSize,
          child: CircularProgressIndicator(
            strokeWidth: AppSpacing.progressStroke,
            semanticsLabel: 'Loading older messages',
          ),
        ),
      ),
    );
  }
}
