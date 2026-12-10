import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base for one-off actions (log in, save...). State goes idle -> loading
/// -> done or error, so buttons can show a spinner and screens can show
/// a friendly error. A second call while loading is ignored (double taps).
abstract class ActionNotifier extends AsyncNotifier<void> {
  /// Synchronous, so the action starts idle instead of loading.
  @override
  void build() {}

  /// Runs [action]; returns true if it succeeded.
  @protected
  Future<bool> run(Future<void> Function() action) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (!ref.mounted) return false;
    state = result;
    return !result.hasError;
  }
}
