import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:kem_cho_metro/features/auth/data/profile.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/checkin/data/checkin_snapshot.dart';
import 'package:kem_cho_metro/features/checkin/providers/checkin_providers.dart';
import 'package:kem_cho_metro/features/friends/providers/friend_request_providers.dart';
import 'package:kem_cho_metro/features/home/data/map_presence.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/home/screens/home_screen.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kem_cho_metro/features/engagement/providers/engagement_providers.dart';

import 'fakes.dart';

MapRider _rider(String id, {FriendStatus status = FriendStatus.none}) =>
    MapRider(
      id: id,
      name: id,
      avatar: AvatarConfig.fromSeed(id.length),
      friendStatus: status,
    );

void main() {
  final timetable = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('CheckinSnapshot', () {
    test('maps station ids to map positions and skips unknown ids', () {
      final snapshot = CheckinSnapshot(
        countsByStationId: const {1: 2, 18: 4, 99: 7},
        myStationId: 18,
        ridersHere: [_rider('asha')],
      );
      const me = Profile(id: 'me', name: 'rider_1', avatarSeed: 4);
      final presence = snapshot.toPresence(timetable.stations, me);
      expect(presence.countsByStation, {0: 2, 17: 4});
      expect(presence.myStation, 17);
      expect(presence.me?.name, 'rider_1');
      expect(presence.ridersHere.single.name, 'asha');
    });

    test('riders are only kept while I am checked in', () {
      final snapshot = CheckinSnapshot(ridersHere: [_rider('asha')]);
      expect(snapshot.toPresence(timetable.stations, null).ridersHere, isEmpty);
    });

    test('reads a riders_at_my_station row', () {
      final rider = CheckinSnapshot.riderFromMap({
        'id': 'u1',
        'name': 'asha',
        'avatar_seed': 3,
        'avatar': null,
        'friend_status': 'requested',
      });
      expect(rider.avatar, AvatarConfig.fromSeed(3));
      expect(rider.friendStatus, FriendStatus.requested);
      expect(FriendStatus.fromName('???'), FriendStatus.none);
    });
  });

  group('Home', () {
    late SharedPreferences prefs;
    late FakeCheckinRepository checkins;
    late FakeFriendRepository friends;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      checkins = FakeCheckinRepository();
      friends = FakeFriendRepository();
    });

    Future<void> pumpHome(
      WidgetTester tester, {
      Size size = const Size(412, 1000),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(
              () => DateTime(2026, 12, 14, 8, 13),
            ),
            timetableProvider.overrideWith((ref) => timetable),
            sharedPreferencesProvider.overrideWithValue(prefs),
            safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
            engagementRepositoryProvider.overrideWithValue(
              FakeEngagementRepository(),
            ),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
            checkinRepositoryProvider.overrideWithValue(checkins),
            friendRepositoryProvider.overrideWithValue(friends),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      final finder = find.text(text);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('Check in here saves the station id and shows me there', (
      tester,
    ) async {
      await pumpHome(tester);
      expect(find.text("Who's here (0)"), findsOneWidget);

      await tapText(tester, 'Check in here');
      expect(checkins.checkIns, [1]); // Thaltej Gam
      expect(find.text('Checked in at Thaltej Gam for 20 minutes.'), findsOne);
      expect(find.text('Checked in · Stay 20 more min'), findsOneWidget);
      expect(find.text("Who's here (1)"), findsOneWidget);
      // Back to the top, where the map is.
      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.text('Thaltej Gam · 1 rider'), findsOneWidget);
    });

    testWidgets('a failed check-in shows a friendly message', (tester) async {
      checkins.checkInError = AppFailure.network;
      await pumpHome(tester);
      await tapText(tester, 'Check in here');
      expect(find.text(AppFailure.network.message), findsOneWidget);
      expect(find.text('Check in here'), findsOneWidget);
    });

    testWidgets('Who is here lists riders; Add turns into Requested', (
      tester,
    ) async {
      checkins.snapshot = CheckinSnapshot(
        countsByStationId: const {1: 4},
        myStationId: 1,
        ridersHere: [
          _rider('asha'),
          _rider('dev', status: FriendStatus.friends),
          _rider('kinjal', status: FriendStatus.incoming),
        ],
      );
      await pumpHome(tester);
      await tapText(tester, "Who's here (4)");

      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('Wants to be friends'), findsOneWidget);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(friends.sent, ['asha']);
      expect(find.text('Requested'), findsOneWidget);
      expect(find.text('Add'), findsNothing);
    });

    testWidgets('Add failure keeps the button and explains', (tester) async {
      friends.error = AppFailure.network;
      checkins.snapshot = CheckinSnapshot(
        countsByStationId: const {1: 2},
        myStationId: 1,
        ridersHere: [_rider('asha')],
      );
      await pumpHome(tester);
      await tapText(tester, "Who's here (2)");
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text(AppFailure.network.message), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('load error shows Retry, which reloads', (tester) async {
      checkins.fetchError = AppFailure.network;
      await pumpHome(tester);
      expect(find.text("Couldn't load riders."), findsOneWidget);

      checkins.fetchError = null;
      checkins.snapshot = const CheckinSnapshot(countsByStationId: {1: 3});
      await tapText(tester, 'Retry');
      expect(find.text("Couldn't load riders."), findsNothing);
      expect(find.text("Who's here (3)"), findsOneWidget);
    });

    testWidgets('reloads every 60 s, so expired check-ins disappear', (
      tester,
    ) async {
      checkins.snapshot = const CheckinSnapshot(countsByStationId: {1: 2});
      await pumpHome(tester);
      expect(find.text("Who's here (2)"), findsOneWidget);
      expect(find.bySemanticsLabel('Thaltej Gam station, 2 riders'), findsOne);

      checkins.snapshot = CheckinSnapshot.empty; // they expired
      await tester.pump(checkinRefresh);
      await tester.pumpAndSettle();
      expect(find.text("Who's here (0)"), findsOneWidget);
      expect(find.bySemanticsLabel('Thaltej Gam station'), findsOneWidget);
    });

    testWidgets('pull down reloads check-ins', (tester) async {
      await pumpHome(tester);
      final before = checkins.fetches;
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(checkins.fetches, greaterThan(before));
    });

    testWidgets('other stations show a count, not names', (tester) async {
      checkins.snapshot = CheckinSnapshot(
        countsByStationId: const {1: 1},
        ridersHere: [_rider('asha')],
      );
      await pumpHome(tester);
      await tapText(tester, "Who's here (1)");
      expect(find.text('1 rider here'), findsOneWidget);
      expect(find.text('asha'), findsNothing);
    });

    testWidgets('sheet fits 360x640 at 1.3x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      checkins.snapshot = CheckinSnapshot(
        countsByStationId: const {1: 4},
        myStationId: 1,
        ridersHere: [
          _rider('a_very_long_nick'),
          _rider('dev', status: FriendStatus.friends),
          _rider('kinjal_rides_daily', status: FriendStatus.incoming),
        ],
      );
      await pumpHome(tester, size: const Size(360, 640));
      await tapText(tester, "Who's here (4)");
      expect(tester.takeException(), isNull);
      expect(find.text('Add'), findsOneWidget);
    });
  });
}
