import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/supabase_client.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/engagement.dart';
import '../data/engagement_repository.dart';

final engagementRepositoryProvider = Provider<EngagementRepository>(
  (ref) => SupabaseEngagementRepository(ref.watch(supabaseClientProvider)),
);

/// How often stats and quests reload while the app is open, so quests done
/// on other screens show up on Home.
const Duration engagementRefresh = Duration(seconds: 60);

/// Reloads the provider every [engagementRefresh] while the app is in the
/// foreground.
void _refreshWhileOpen(Ref ref) {
  final timer = Timer.periodic(engagementRefresh, (_) {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(timer.cancel);
}

final userStatsProvider = FutureProvider.autoDispose<UserStats>((ref) {
  ref.watch(isSignedInProvider.select((s) => s.value));
  _refreshWhileOpen(ref);
  return ref.watch(engagementRepositoryProvider).fetchStats();
}, retry: (_, _) => null);

final dailyQuestsProvider = FutureProvider.autoDispose<DailyQuests>((ref) {
  ref.watch(isSignedInProvider.select((s) => s.value));
  _refreshWhileOpen(ref);
  return ref.watch(engagementRepositoryProvider).fetchQuests();
}, retry: (_, _) => null);

/// Station id -> when I first rode from it.
final stampsProvider = FutureProvider.autoDispose<Map<int, DateTime>>((ref) {
  ref.watch(isSignedInProvider.select((s) => s.value));
  return ref.watch(engagementRepositoryProvider).fetchStamps();
}, retry: (_, _) => null);

/// Reloads everything after something that changes it (a new ride).
void refreshEngagement(Ref ref) {
  ref
    ..invalidate(userStatsProvider)
    ..invalidate(dailyQuestsProvider)
    ..invalidate(stampsProvider);
}
