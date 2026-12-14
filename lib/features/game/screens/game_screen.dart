import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/providers/profile_providers.dart';
import '../../home/data/map_presence.dart';
import '../data/game.dart';
import '../providers/game_providers.dart';
import '../widgets/game_board.dart';

/// Tic-tac-toe with [friend], or with a random rider on a ride when
/// [friend] is null. Closing the screen leaves the game.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, this.friend});

  final MapRider? friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendId = friend?.id;
    final match = ref.watch(matchProvider(friendId));
    return Scaffold(
      appBar: AppBar(title: const Text('Tic-tac-toe')),
      body: SafeArea(
        child: match.when(
          skipLoadingOnRefresh: true,
          loading: () => LoadingView(
            message: friend == null
                ? 'Finding a rider...'
                : 'Inviting ${friend!.name}...',
          ),
          error: (error, _) => ErrorView(
            title: "Couldn't start a game",
            message: AppFailure.messageOf(error),
            onRetry: () => ref.invalidate(matchProvider(friendId)),
          ),
          data: (game) => game.status == GameStatus.waiting
              ? _Waiting(friendId: friendId, game: game, friend: friend)
              : _Playing(friendId: friendId, game: game),
        ),
      ),
    );
  }
}

/// Leaves the game, then closes the screen.
Future<void> _leave(
  BuildContext context,
  WidgetRef ref,
  String? friendId,
) async {
  try {
    await ref.read(matchProvider(friendId).notifier).leave();
  } on Object {
    // Leaving is best effort: the game ends for the other player anyway
    // once I stop answering.
  }
  if (context.mounted) Navigator.of(context).maybePop();
}

class _Waiting extends ConsumerWidget {
  const _Waiting({required this.friendId, required this.game, this.friend});

  final String? friendId;
  final Game game;
  final MapRider? friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider.select((p) => p.value?.id));
    final otherId = game.opponentOf(me);
    final name =
        friend?.name ??
        (otherId == null
            ? null
            : ref.watch(gameRiderProvider(otherId)).value?.name);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: AppSpacing.heroIcon,
              child: CircularProgressIndicator(
                strokeWidth: AppSpacing.progressStroke,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Semantics(
              liveRegion: true,
              child: Text(
                name == null
                    ? 'Looking for a rider...'
                    : 'Waiting for $name...',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              name == null
                  ? "We'll pair you with someone on a ride. Keep this open."
                  : 'They can join from your chat. Keep this open.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: context.colors.muted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.outlined,
              expand: false,
              onPressed: () => _leave(context, ref, friendId),
            ),
          ],
        ),
      ),
    );
  }
}

class _Playing extends ConsumerWidget {
  const _Playing({required this.friendId, required this.game});

  final String? friendId;
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider.select((p) => p.value?.id));
    final myMark = game.markOf(me);
    final otherId = game.opponentOf(me);
    final other = otherId == null
        ? null
        : ref.watch(gameRiderProvider(otherId)).value;
    final otherName = other?.name ?? 'Your opponent';
    final action = gameActionProvider(friendId);
    final busy = ref.watch(action.select((s) => s.isLoading));
    final silent = ref.watch(opponentSilentProvider(friendId));
    final myTurn = game.isMyTurn(me);

    Future<void> act(Future<bool> Function(GameAction a) run) async {
      final ok = await run(ref.read(action.notifier));
      if (!ok && context.mounted) {
        final error = ref.read(action).error;
        if (error != null) {
          showAppSnack(context, AppFailure.messageOf(error), isError: true);
        }
      }
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      child: Column(
        children: [
          _Players(
            myMark: myMark ?? Mark.x,
            other: other,
            otherName: otherName,
          ),
          const SizedBox(height: AppSpacing.xl),
          Semantics(
            liveRegion: true,
            child: Text(
              _status(game, myMark, otherName),
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                color: myTurn ? colors.orangeText : null,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GameBoard(
            board: game.board,
            winLine: game.winLine,
            onTap: myTurn && !busy ? (cell) => act((a) => a.move(cell)) : null,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (silent && !game.isOver) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "$otherName hasn't moved for a minute.",
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Opponent left, you win',
                    isLoading: busy,
                    onPressed: () => act((a) => a.claimTimeout()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (game.isOver) ...[
            if (game.rematchId != null) ...[
              Text(
                '$otherName wants a rematch!',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppButton(
              label: game.rematchId != null ? 'Accept rematch' : 'Rematch',
              icon: Icons.replay_rounded,
              isLoading: busy,
              onPressed: () => act((a) => a.rematch()),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: 'Leave',
            variant: AppButtonVariant.outlined,
            onPressed: busy ? null : () => _leave(context, ref, friendId),
          ),
        ],
      ),
    );
  }

  static String _status(Game game, Mark? mine, String other) {
    if (!game.isOver) {
      return game.turn == mine ? 'Your turn' : "$other's turn";
    }
    if (game.isDraw) return "It's a draw!";
    final won = game.winner == mine;
    return switch (game.endReason) {
      EndReason.left => won ? '$other left. You win!' : 'You left the game.',
      EndReason.timeout =>
        won ? 'Opponent left, you win!' : "Time's up. $other wins.",
      _ => won ? 'You win!' : '$other wins!',
    };
  }
}

/// "You X" and the other player's avatar and name with their mark.
class _Players extends StatelessWidget {
  const _Players({
    required this.myMark,
    required this.other,
    required this.otherName,
  });

  final Mark myMark;
  final MapRider? other;
  final String otherName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    Color markColor(Mark m) => m == Mark.x ? colors.orangeText : colors.skyText;
    final other = this.other;
    return Row(
      children: [
        Expanded(
          child: Text(
            'You · ${myMark.symbol}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(color: markColor(myMark)),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        if (other != null) ...[
          AppAvatar(config: other.avatar, size: AppAvatarSize.small),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            '$otherName · ${myMark.other.symbol}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: markColor(myMark.other),
            ),
          ),
        ),
      ],
    );
  }
}
