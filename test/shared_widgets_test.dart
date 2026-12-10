import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/debug/widget_preview_screen.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/widgets/app_avatar.dart';
import 'package:kem_cho_metro/core/widgets/app_button.dart';
import 'package:kem_cho_metro/core/widgets/app_text_field.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

void main() {
  for (final mode in ['light', 'dark']) {
    testWidgets('Preview ($mode) has no overflow at 360x640 and 1.3x text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({'theme_mode': mode});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const WidgetPreviewApp(),
        ),
      );
      // Scroll to the end so every section gets built and laid out.
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      while (position.pixels < position.maxScrollExtent) {
        position.jumpTo(position.pixels + 300);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(find.text('Error'), findsOneWidget);
    });
  }

  test('Same seed gives the same avatar, different seeds vary', () {
    expect(AvatarTraits.fromSeed(42), AvatarTraits.fromSeed(42));
    final looks = {for (var s = 0; s < 12; s++) AvatarTraits.fromSeed(s)};
    expect(looks.length, greaterThan(8));
  });

  testWidgets('Loading button ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(AppButton(label: 'Save', isLoading: true, onPressed: () => taps++)),
    );
    await tester.tap(find.byType(FilledButton));
    expect(taps, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Password field toggles visibility', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppTextField(label: 'Password', obscure: true)),
    );
    bool obscured() =>
        tester.widget<TextField>(find.byType(TextField)).obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
  });
}
