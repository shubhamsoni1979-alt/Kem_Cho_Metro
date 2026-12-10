import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local_storage.dart';
import '../data/theme_repository.dart';

final themeRepositoryProvider = Provider<ThemeRepository>(
  (ref) => ThemeRepository(ref.watch(sharedPreferencesProvider)),
);

/// Current theme mode: system by default, or the user's saved choice.
/// Synchronous because preferences are loaded before the app starts.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(themeRepositoryProvider).load();

  /// Switches to the opposite of what is on screen now and remembers it.
  Future<void> toggle(Brightness current) async {
    final next = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await ref.read(themeRepositoryProvider).save(next);
  }
}
