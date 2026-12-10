import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/timetable.dart';
import '../data/timetable_repository.dart';

final timetableRepositoryProvider = Provider<TimetableRepository>(
  (ref) => TimetableRepository(rootBundle),
);

/// The timetable, loaded once per app run.
final timetableProvider = FutureProvider<Timetable>(
  (ref) => ref.watch(timetableRepositoryProvider).load(),
);

/// Index of the chosen station. Kept for the whole session.
final selectedStationProvider = NotifierProvider<SelectedStationNotifier, int>(
  SelectedStationNotifier.new,
);

class SelectedStationNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

/// The current time. Overridden in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// How often the next-train chips refresh.
const Duration nextTrainsRefresh = Duration(seconds: 30);

/// Next three trains at the selected station. Recomputes every 30 seconds
/// and instantly when the station changes; stops when nothing watches it.
final nextTrainsProvider = Provider.autoDispose<AsyncValue<NextTrains>>((ref) {
  final timer = Timer.periodic(nextTrainsRefresh, (_) => ref.invalidateSelf());
  ref.onDispose(timer.cancel);

  final index = ref.watch(selectedStationProvider);
  final now = ref.watch(clockProvider)();
  return ref
      .watch(timetableProvider)
      .whenData((timetable) => timetable.nextTrains(index, now));
});
