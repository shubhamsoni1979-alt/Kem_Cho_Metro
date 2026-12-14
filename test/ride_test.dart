import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/core/utils/formatters.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/ride/data/ride_failure.dart';
import 'package:kem_cho_metro/features/ride/data/ride_repository.dart';
import 'package:kem_cho_metro/features/ride/data/ride_session.dart';
import 'package:kem_cho_metro/features/ride/providers/chat_providers.dart';
import 'package:kem_cho_metro/features/ride/providers/ride_providers.dart';
import 'package:kem_cho_metro/features/ride/screens/ride_room_screen.dart';
import 'package:kem_cho_metro/features/ride/widgets/ride_countdown.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kem_cho_metro/features/engagement/providers/engagement_providers.dart';

import 'fakes.dart';

void main() {
  final timetable = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('start-ride errors', () {
    AppFailure map(int status, Object? details) =>
        SupabaseRideRepository.mapFunctionError(status, details);

    test('each server code has a friendly message', () {
      expect(map(403, {'error': 'too_far'}), RideFailure.tooFar);
      expect(map(403, {'error': 'mocked_location'}), RideFailure.mocked);
      expect(map(422, {'error': 'low_accuracy'}), RideFailure.lowAccuracy);
      expect(map(429, {'error': 'rate_limited'}), RideFailure.rateLimited);
      expect(map(503, {'error': 'not_configured'}), RideFailure.notReady);
      expect(map(401, {'error': 'not_signed_in'}), RideFailure.signedOut);
    });

    test('JSON text, unknown codes and junk are handled', () {
      expect(map(403, '{"error":"too_far"}'), RideFailure.tooFar);
      expect(map(401, 'Unauthorized'), RideFailure.signedOut);
      expect(map(500, {'error': 'server_error'}), AppFailure.unknown);
      expect(map(500, null), AppFailure.unknown);
    });

    test('Go to a metro station first', () {
      expect(RideFailure.tooFar.message, startsWith('Go to a metro station'));
    });
  });

  test('RideSession reads the function reply', () {
    final s = RideSession.fromMap(const {
      'station': 5,
      'expires_at': '2026-12-15T03:30:00.000Z',
    });
    expect(s.stationId, 5);
    expect(s.expiresAt.isUtc, isFalse);
    expect(RideSession.fromMap(s.toMap()), s);
  });

  test('countdown format', () {
    expect(formatCountdown(const Duration(minutes: 45)), '45:00');
    expect(formatCountdown(const Duration(minutes: 44, seconds: 9)), '44:09');
    expect(formatCountdown(const Duration(seconds: -3)), '00:00');
  });

  group('RideRoomScreen', () {
    late DateTime now;
    late FakeRideRepository rides;
    late FakeLocationSource location;

    setUp(() {
      now = DateTime(2026, 12, 15, 8, 0);
      rides = FakeRideRepository();
      location = FakeLocationSource();
    });

    Future<void> pump(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            timetableProvider.overrideWith((ref) => timetable),
            rideRepositoryProvider.overrideWithValue(rides),
            locationSourceProvider.overrideWithValue(location),
            chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
            safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
            engagementRepositoryProvider.overrideWithValue(
              FakeEngagementRepository(),
            ),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RideRoomScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('right location unlocks; the room locks again at expiry', (
      tester,
    ) async {
      rides.next = RideSession(
        stationId: 5,
        expiresAt: now.add(const Duration(minutes: 45)),
      );
      await pump(tester);
      expect(
        find.text('The ride room opens when you are on the metro'),
        findsOneWidget,
      );

      await tester.tap(find.text("I'm on the metro"));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Icebreaker: '), findsOne);
      expect(find.text('45:00'), findsOneWidget);

      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('44:59'), findsOneWidget);

      now = now.add(const Duration(minutes: 45));
      await tester.pump(const Duration(minutes: 45));
      await tester.pump();
      expect(
        find.text('The ride room opens when you are on the metro'),
        findsOneWidget,
      );
      expect(find.byType(RideCountdown), findsNothing);
    });

    testWidgets('wrong location says go to a station', (tester) async {
      rides.startError = RideFailure.tooFar;
      await pump(tester);
      await tester.tap(find.text("I'm on the metro"));
      await tester.pump();
      await tester.pump();
      expect(find.text(RideFailure.tooFar.message), findsOneWidget);
      expect(find.text('Open settings'), findsNothing);
    });

    testWidgets('blocked permission offers Open settings', (tester) async {
      rides.startError = RideFailure.permissionBlocked;
      await pump(tester);
      await tester.tap(find.text("I'm on the metro"));
      await tester.pump();
      await tester.pump();
      expect(find.text(RideFailure.permissionBlocked.message), findsOneWidget);

      await tester.tap(find.text('Open settings'));
      expect(location.opened, [SettingsFix.app]);
    });

    testWidgets('an open session shows the room straight away', (tester) async {
      rides.active = RideSession(
        stationId: 1,
        expiresAt: now.add(const Duration(minutes: 10)),
      );
      await pump(tester);
      expect(find.textContaining('Icebreaker: '), findsOne);
      expect(find.text('10:00'), findsOneWidget);
    });

    testWidgets('load error shows Retry', (tester) async {
      rides.fetchError = AppFailure.network;
      await pump(tester);
      expect(find.text("Couldn't open the ride room"), findsOneWidget);

      rides.fetchError = null;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(find.text("I'm on the metro"), findsOneWidget);
    });

    testWidgets('locked view fits 360x640 at 1.3x with an error', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      rides.startError = RideFailure.permissionBlocked;
      await pump(tester);
      await tester.tap(find.text("I'm on the metro"));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
