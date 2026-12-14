import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/home/data/map_presence.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/map_providers.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/home/screens/home_screen.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kem_cho_metro/features/engagement/providers/engagement_providers.dart';

import 'fakes.dart';

MapRider _rider(String id, int seed) =>
    MapRider(id: id, name: id, avatar: AvatarConfig.fromSeed(seed));

/// Me + 2 riders at Thaltej Gam, a friend at Shahpur, a busy Kalupur.
final _sample = MapPresence(
  countsByStation: const {0: 3, 8: 1, 10: 5},
  me: _rider('rider_1', 4),
  myStation: 0,
  ridersHere: [_rider('asha', 1), _rider('vivek', 2)],
  friends: [FriendOnMap(rider: _rider('mehul', 3), station: 8)],
);

void main() {
  final timetable = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget app({MapPresence presence = MapPresence.empty}) => ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, 8, 13)),
      timetableProvider.overrideWith((ref) => timetable),
      sharedPreferencesProvider.overrideWithValue(prefs),
      safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
      engagementRepositoryProvider.overrideWithValue(
        FakeEngagementRepository(),
      ),
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      mapPresenceProvider.overrideWithValue(AsyncData(presence)),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
  );

  testWidgets('map shows my group, friends and who is here', (tester) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(presence: _sample));
    await tester.pumpAndSettle();

    expect(find.text('Thaltej Gam · 3 riders'), findsOneWidget);
    expect(find.bySemanticsLabel('mehul, friend'), findsOneWidget);

    final button = find.text("Who's here (3)");
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('asha'), findsOneWidget);
    expect(find.text('vivek'), findsOneWidget);
  });

  testWidgets('another station shows a count, never names', (tester) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(presence: _sample));
    await tester.pumpAndSettle();
    final kalupur = find.bySemanticsLabel('Kalupur Railway Station station');
    await tester.ensureVisible(kalupur);
    await tester.pumpAndSettle();
    await tester.tap(kalupur);
    await tester.pump();

    final button = find.text("Who's here (5)");
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('5 riders here'), findsOneWidget);
    expect(find.text('asha'), findsNothing);
  });

  testWidgets('Ghost mode is on by default and the choice is saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final ghost = find.byType(Switch);
    await tester.ensureVisible(ghost);
    await tester.pumpAndSettle();
    expect(find.text("Friends can't see your station."), findsOneWidget);

    await tester.tap(ghost);
    await tester.pumpAndSettle();
    expect(
      find.text('Friends can see which station you are at.'),
      findsOneWidget,
    );
    expect(prefs.getBool('ghost_mode'), isFalse);
  });

  testWidgets('map with riders fits 360x640 at 1.3x', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(app(presence: _sample));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
