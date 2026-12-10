import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/widgets/startup_error_app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Startup error screen shows a friendly message', (tester) async {
    await tester.pumpWidget(
      const StartupErrorApp(title: 'Setup needed', message: 'Keys missing'),
    );

    expect(find.text('Setup needed'), findsOneWidget);
    expect(find.text('Keys missing'), findsOneWidget);
  });

  testWidgets('No overflow on a 360x640 screen at 1.3x text', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      const StartupErrorApp(
        title: 'Setup needed',
        message:
            'SUPABASE_URL or SUPABASE_ANON_KEY is missing. Run the app '
            'with --dart-define=SUPABASE_URL=... and '
            '--dart-define=SUPABASE_ANON_KEY=...',
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
