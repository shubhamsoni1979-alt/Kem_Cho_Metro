import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/debug/widget_preview_screen.dart';
import 'package:kem_cho_metro/core/theme/app_colors.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:kem_cho_metro/features/settings/providers/theme_mode_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

Future<ProviderContainer> _container([
  Map<String, Object> saved = const {},
]) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('Text contrast meets WCAG AA (4.5:1)', () {
    for (final (name, c) in [
      ('light', AppColors.light),
      ('dark', AppColors.dark),
    ]) {
      test(name, () {
        expect(_contrast(c.text, c.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.text, c.card), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.muted, c.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.muted, c.card), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.onOrange, c.orange), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.error, c.background), greaterThanOrEqualTo(4.5));
        expect(
          _contrast(c.orangeText, c.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(_contrast(c.skyText, c.background), greaterThanOrEqualTo(4.5));
        // Passport stamp dates and game marks sit on cards.
        expect(_contrast(c.orangeText, c.card), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.skyText, c.card), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.onError, c.error), greaterThanOrEqualTo(4.5));
        // Snack bar: background-coloured text on a text-coloured bar.
        expect(_contrast(c.background, c.text), greaterThanOrEqualTo(4.5));
      });
    }
  });

  test('Theme follows the system until the user picks a mode', () async {
    final container = await _container();
    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test('Toggle switches mode and is saved for next launch', () async {
    final container = await _container();
    await container.read(themeModeProvider.notifier).toggle(Brightness.light);
    expect(container.read(themeModeProvider), ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'dark');

    final restarted = await _container({'theme_mode': 'dark'});
    expect(restarted.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('Header toggle switches the whole app to dark', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const WidgetPreviewApp(),
      ),
    );
    Color background() =>
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor ??
        Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor;

    expect(background(), AppColors.light.background);
    await tester.tap(find.byTooltip('Switch to dark mode'));
    // The preview has endless spinners, so wait for the theme fade instead.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(background(), AppColors.dark.background);
    expect(find.byTooltip('Switch to light mode'), findsOneWidget);
  });
}
