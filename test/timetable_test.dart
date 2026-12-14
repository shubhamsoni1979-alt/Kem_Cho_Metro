import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/checkin/providers/checkin_providers.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/home/screens/home_screen.dart';
import 'package:kem_cho_metro/features/home/widgets/station_info_card.dart';
import 'package:kem_cho_metro/features/home/widgets/station_tile.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kem_cho_metro/features/engagement/providers/engagement_providers.dart';

import 'fakes.dart';

Timetable _load() => Timetable.fromMap(
  jsonDecode(File('assets/timetable.json').readAsStringSync())
      as Map<String, dynamic>,
);

DateTime _at(int h, int m) => DateTime(2026, 12, 10, h, m);

void main() {
  final timetable = _load();

  test('asset has 18 stations from Thaltej Gam to Vastral Gam', () {
    expect(timetable.stations, hasLength(18));
    expect(timetable.stations.first.name, 'Thaltej Gam');
    expect(timetable.stations.last.name, 'Vastral Gam');
    expect(Timetable.fromMap(timetable.toMap()).stations, timetable.stations);
  });

  test('middle station merges both directions in time order', () {
    // Station 6: eastbound +10 min, westbound +24 min from the terminals.
    final next = timetable.nextTrains(5, _at(8, 13));
    expect(next.trains.map((t) => (t.minutesAway, t.towards)), [
      (1, 'Thaltej Gam'),
      (7, 'Vastral Gam'),
      (11, 'Thaltej Gam'),
    ]);
    expect(next.trains.first.time, _at(8, 14));
  });

  test('terminal only shows trains leaving it', () {
    final next = timetable.nextTrains(0, _at(8, 13));
    expect(next.trains.every((t) => t.towards == 'Vastral Gam'), isTrue);
    expect(next.trains.first.minutesAway, 7);
  });

  test('before the first train: resumes today', () {
    final next = timetable.nextTrains(0, _at(5, 0));
    expect(next.trains.first.time, _at(6, 20));
  });

  test('after the last train: resumes tomorrow morning', () {
    final next = timetable.nextTrains(0, _at(23, 30));
    expect(next.trains, isEmpty);
    expect(next.resumesAt, DateTime(2026, 12, 11, 6, 20));
  });

  group('Home', () {
    late DateTime now;
    late SharedPreferences prefs;

    Widget app() => ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        timetableProvider.overrideWith((ref) => timetable),
        sharedPreferencesProvider.overrideWithValue(prefs),
        safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
        engagementRepositoryProvider.overrideWithValue(
          FakeEngagementRepository(),
        ),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        checkinRepositoryProvider.overrideWithValue(FakeCheckinRepository()),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    );

    setUp(() async {
      now = _at(8, 13);
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets('greets the rider and selecting a station updates trains', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Kem cho, rider_1!'), findsOneWidget);
      expect(find.text('in 7 min'), findsOneWidget); // Thaltej Gam

      // Tap the station dot on the map.
      await tester.tap(find.bySemanticsLabel('Gujarat University station'));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(StationInfoCard),
          matching: find.text('Gujarat University'),
        ),
        findsOneWidget,
      );
      // Station 5: eastbound 08:18 (5 min), westbound 08:16 (3 min).
      expect(find.text('in 3 min'), findsOneWidget);
    });

    testWidgets('chips refresh on the 30-second timer', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('in 7 min'), findsOneWidget);

      now = _at(8, 15);
      await tester.pump(nextTrainsRefresh);
      expect(find.text('in 5 min'), findsOneWidget);
    });

    testWidgets('outside service hours shows when service resumes', (
      tester,
    ) async {
      now = _at(23, 30);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.textContaining('Service resumes at'), findsOneWidget);
    });

    testWidgets('all 18 stations scroll without errors at 360x640, 1.3x', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Vastral Gam'),
        find.byType(ListView),
        const Offset(0, -200),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(StationTile), findsWidgets);
    });
  });
}
