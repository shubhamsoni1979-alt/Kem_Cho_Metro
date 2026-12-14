import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../home/providers/timetable_providers.dart';
import '../data/engagement.dart';
import '../providers/engagement_providers.dart';
import '../screens/passport_screen.dart';

/// Home's daily row: ride streak, today's three quests and the passport.
class TodayCard extends ConsumerWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(userStatsProvider);
    final quests = ref.watch(dailyQuestsProvider);
    final now = ref.watch(clockProvider)();
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    if (stats.hasError || quests.hasError) {
      return AppCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                "Couldn't load your streak and quests.",
                style: textTheme.bodyMedium,
              ),
            ),
            TextButton(
              onPressed: () => refreshEngagementFrom(ref),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final s = stats.value;
    final q = quests.value;
    final streak = s?.currentStreak(now) ?? 0;
    final streakText = s == null
        ? 'Loading your streak...'
        : streak == 0
        ? 'Ride today to start a streak'
        : streakLabel(streak);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                color: streak > 0 ? colors.orange : colors.muted,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(streakText, style: textTheme.titleMedium),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            q == null
                ? "Today's quests"
                : "Today's quests · ${q.done}/${DailyQuests.total}",
            style: textTheme.labelLarge?.copyWith(color: colors.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _Quest(label: 'Say hi in the room', done: q?.saidHi),
              _Quest(label: 'Play one game', done: q?.playedGame),
              _Quest(label: 'Add one friend', done: q?.addedFriend),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PassportScreen()),
              ),
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('Station passport'),
            ),
          ),
        ],
      ),
    );
  }

  static void refreshEngagementFrom(WidgetRef ref) {
    ref
      ..invalidate(userStatsProvider)
      ..invalidate(dailyQuestsProvider);
  }
}

/// One quest: a tick when done, an empty circle when not, nothing yet
/// while loading.
class _Quest extends StatelessWidget {
  const _Quest({required this.label, required this.done});

  final String label;

  /// Null while loading.
  final bool? done;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDone = done ?? false;
    return Semantics(
      label:
          '$label, ${done == null
              ? 'loading'
              : isDone
              ? 'done'
              : 'not done'}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(color: isDone ? colors.orange : colors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isDone
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: AppSpacing.lg,
              color: isDone ? colors.orange : colors.muted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(label, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}
