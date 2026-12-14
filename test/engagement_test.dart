import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/core/utils/ist_date.dart';
import 'package:kem_cho_metro/features/engagement/data/engagement.dart';
import 'package:kem_cho_metro/features/engagement/data/icebreakers.dart';
import 'package:kem_cho_metro/features/engagement/providers/engagement_providers.dart';
import 'package:kem_cho_metro/features/engagement/screens/passport_screen.dart';
import 'package:kem_cho_metro/features/engagement/widgets/today_card.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/ride/data/ride_session.dart';
import 'package:kem_cho_metro/features/ride/providers/ride_providers.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  final timetable = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('Ahmedabad dates', () {
    test('the day changes at midnight IST, not UTC', () {
      // 18:29 UTC = 23:59 IST; 18:30 UTC = 00:00 IST the next day.
      expect(
        IstDate.of(DateTime.utc(2026, 12, 19, 18, 29)),
        DateTime.utc(2026, 12, 19),
      );
      expect(
        IstDate.of(DateTime.utc(2026, 12, 19, 18, 30)),
        DateTime.utc(2026, 12, 20),
      );
      expect(IstDate.dayOfYear(DateTime.utc(2026, 1, 1, 6)), 1);
      expect(IstDate.dayOfYear(DateTime.utc(2026, 12, 31, 6)), 365);
    });
  });

  group('streak', () {
    final now = DateTime.utc(2026, 12, 20, 6); // 20 Dec, 11:30 IST
    UserStats rodeOn(int day) =>
        UserStats(streak: 4, lastRideDate: DateTime.utc(2026, 12, day));

    test('counts while I rode today or yesterday, else 0', () {
      expect(rodeOn(20).currentStreak(now), 4);
      expect(rodeOn(19).currentStreak(now), 4);
      expect(rodeOn(18).currentStreak(now), 0);
      expect(UserStats.empty.currentStreak(now), 0);
      expect(rodeOn(20).rodeToday(now), isTrue);
      expect(rodeOn(19).rodeToday(now), isFalse);
    });

    test('reads a user_stats row', () {
      final s = UserStats.fromMap(const {
        'streak': 3,
        'last_ride_date': '2026-12-19',
        'rides': 9,
      });
      expect(s.streak, 3);
      expect(s.lastRideDate, DateTime.utc(2026, 12, 19));
      expect(s.rides, 9);
    });

    test('quests count what is done', () {
      expect(const DailyQuests().done, 0);
      expect(
        DailyQuests.fromMap(const {
          'said_hi': true,
          'played_game': false,
          'added_friend': true,
        }).done,
        2,
      );
    });

    test('starting a ride reloads the streak', () async {
      final engagement = FakeEngagementRepository();
      final rides = FakeRideRepository()
        ..next = RideSession(
          stationId: 1,
          expiresAt: DateTime.now().add(const Duration(minutes: 45)),
        );
      final container = ProviderContainer(
        overrides: [
          engagementRepositoryProvider.overrideWithValue(engagement),
          rideRepositoryProvider.overrideWithValue(rides),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(userStatsProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(userStatsProvider.future);
      expect(engagement.statsCalls, 1);
      await container.read(startRideProvider.notifier).start();
      await container.read(userStatsProvider.future);
      expect(engagement.statsCalls, 2);
    });
  });

  group('icebreakers', () {
    test('60 short, different questions', () {
      expect(Icebreakers.all, hasLength(60));
      expect(Icebreakers.all.toSet(), hasLength(60));
      for (final q in Icebreakers.all) {
        expect(q.length, lessThanOrEqualTo(60), reason: q);
      }
    });

    test('same all day, different the next day', () {
      final morning = Icebreakers.forDay(DateTime.utc(2026, 12, 19, 1));
      final night = Icebreakers.forDay(DateTime.utc(2026, 12, 19, 18, 29));
      final tomorrow = Icebreakers.forDay(DateTime.utc(2026, 12, 19, 18, 30));
      expect(night, morning);
      expect(tomorrow, isNot(morning));
    });
  });

  group('screens', () {
    late FakeEngagementRepository engagement;
    final now = DateTime(2026, 12, 20, 9);

    setUp(() => engagement = FakeEngagementRepository());

    Future<void> pump(
      WidgetTester tester,
      Widget home, {
      Size size = const Size(412, 900),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            timetableProvider.overrideWith((ref) => timetable),
            engagementRepositoryProvider.overrideWithValue(engagement),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: SingleChildScrollView(child: home)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('today card: streak and quests', (tester) async {
      engagement
        ..stats = UserStats(streak: 3, lastRideDate: IstDate.of(now), rides: 5)
        ..quests = const DailyQuests(saidHi: true);
      await pump(tester, const TodayCard());
      expect(find.text('3-day streak'), findsOneWidget);
      expect(find.text("Today's quests · 1/3"), findsOneWidget);
      expect(find.bySemanticsLabel('Say hi in the room, done'), findsOneWidget);
      expect(find.bySemanticsLabel('Play one game, not done'), findsOneWidget);
    });

    testWidgets('a missed day shows how to start again', (tester) async {
      engagement.stats = UserStats(
        streak: 8,
        lastRideDate: IstDate.of(now).subtract(const Duration(days: 2)),
      );
      await pump(tester, const TodayCard());
      expect(find.text('Ride today to start a streak'), findsOneWidget);
    });

    testWidgets('today card error offers Retry', (tester) async {
      engagement.error = AppFailure.network;
      await pump(tester, const TodayCard());
      expect(
        find.text("Couldn't load your streak and quests."),
        findsOneWidget,
      );
      engagement.error = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Ride today to start a streak'), findsOneWidget);
    });

    testWidgets('passport: 18 stations, stamped ones dated', (tester) async {
      engagement.stamps = {
        1: DateTime(2026, 12, 12),
        9: DateTime(2026, 12, 18),
      };
      tester.view.physicalSize = const Size(412, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            timetableProvider.overrideWith((ref) => timetable),
            engagementRepositoryProvider.overrideWithValue(engagement),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const PassportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2/18'), findsOneWidget);
      final first = timetable.stations.first.name;
      expect(
        find.bySemanticsLabel('$first, stamped 12 Dec 2026'),
        findsOneWidget,
      );
      expect(find.text('Not yet'), findsNWidgets(16));
    });

    testWidgets('passport: no stamps yet, and errors offer Retry', (
      tester,
    ) async {
      engagement.error = AppFailure.network;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            timetableProvider.overrideWith((ref) => timetable),
            engagementRepositoryProvider.overrideWithValue(engagement),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const PassportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load your stamps"), findsOneWidget);
      engagement.error = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('0/18'), findsOneWidget);
      expect(
        find.text('Start a ride at any station to get your first stamp.'),
        findsOneWidget,
      );
    });

    testWidgets('fits 360x640 at 1.3x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      engagement.stamps = {
        for (var i = 1; i <= 18; i++) i: DateTime(2026, 12, i),
      };
      await pump(tester, const TodayCard(), size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Station passport'));
      await tester.pumpAndSettle();
      expect(find.byType(PassportScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
