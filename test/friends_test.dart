import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/dm/providers/dm_providers.dart';
import 'package:kem_cho_metro/features/dm/screens/dm_screen.dart';
import 'package:kem_cho_metro/features/friends/data/friend_entry.dart';
import 'package:kem_cho_metro/features/friends/data/friend_repository.dart';
import 'package:kem_cho_metro/features/friends/providers/friend_request_providers.dart';
import 'package:kem_cho_metro/features/friends/screens/friends_screen.dart';
import 'package:kem_cho_metro/features/friends/widgets/requests_badge.dart';
import 'package:kem_cho_metro/features/home/data/map_presence.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

FriendEntry _entry(
  String name, {
  bool accepted = true,
  bool incoming = false,
  int seed = 1,
}) => FriendEntry(
  friendshipId: 'f-$name',
  rider: MapRider(id: name, name: name, avatar: AvatarConfig.fromSeed(seed)),
  accepted: accepted,
  incoming: incoming,
  createdAt: DateTime(2026, 12, 19),
);

void main() {
  group('data', () {
    test('friend_list rows read safely', () {
      final e = FriendEntry.fromMap(const {
        'friendship_id': 'f1',
        'other_id': 'u2',
        'other_name': 'asha',
        'other_avatar_seed': 3,
        'other_avatar': null,
        'status': 'pending',
        'incoming': true,
        'created_at': '2026-12-19T02:30:00Z',
      });
      expect(e.accepted, isFalse);
      expect(e.incoming, isTrue);
      expect(e.rider.avatar, AvatarConfig.fromSeed(3));
      expect(e.rider.friendStatus, FriendStatus.incoming);
    });

    test('lists split into friends, requests and sent; friends A to Z', () {
      final lists = FriendLists.from([
        _entry('zoya'),
        _entry('asha', accepted: false, incoming: true),
        _entry('Bina'),
        _entry('vivek', accepted: false),
      ]);
      expect(lists.friends.map((e) => e.rider.name), ['Bina', 'zoya']);
      expect(lists.incoming.single.rider.name, 'asha');
      expect(lists.sent.single.rider.name, 'vivek');
    });

    test('server errors become friendly messages', () {
      AppFailure map(Object e) => SupabaseFriendRepository.mapError(e);
      expect(
        map(const PostgrestException(message: 'request_limit', code: 'P0001')),
        SupabaseFriendRepository.requestLimit,
      );
      expect(
        map(const PostgrestException(message: 'not_accepting', code: 'P0001')),
        SupabaseFriendRepository.notAccepting,
      );
      expect(
        map(const PostgrestException(message: 'rls', code: '42501')),
        SupabaseFriendRepository.notAllowed,
      );
      expect(map(Exception('boom')), AppFailure.unknown);
    });
  });

  group('FriendsScreen', () {
    late FakeFriendRepository friends;
    late FakeSafetyRepository safety;

    setUp(() {
      friends = FakeFriendRepository(
        entries: [
          _entry('mehul', seed: 3),
          _entry('kinjal', seed: 7),
          _entry('asha', accepted: false, incoming: true),
          _entry('dev', accepted: false, incoming: true),
          _entry('vivek', accepted: false),
        ],
      );
      safety = FakeSafetyRepository();
    });

    Future<void> pump(
      WidgetTester tester, {
      Size? size,
      Widget home = const FriendsScreen(),
    }) async {
      tester.view.physicalSize = size ?? const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendRepositoryProvider.overrideWithValue(friends),
            safetyRepositoryProvider.overrideWithValue(safety),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
            dmRepositoryProvider.overrideWithValue(FakeDmRepository()),
          ],
          child: MaterialApp(theme: AppTheme.light, home: home),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openTab(WidgetTester tester, String name) async {
      await tester.tap(find.widgetWithText(Tab, name));
      await tester.pumpAndSettle();
    }

    testWidgets('three tabs; friends first; requests show a count', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('mehul'), findsOneWidget);
      expect(find.text('kinjal'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Tab), matching: find.text('2')),
        findsOneWidget,
      );
      await openTab(tester, 'Requests');
      expect(find.text('asha'), findsOneWidget);
      expect(find.text('dev'), findsOneWidget);
      await openTab(tester, 'Sent');
      expect(find.text('vivek'), findsOneWidget);
    });

    testWidgets('accept moves a request to friends', (tester) async {
      await pump(tester);
      await openTab(tester, 'Requests');
      await tester.tap(find.text('Accept').first);
      await tester.pumpAndSettle();
      expect(friends.accepted, ['f-asha']);
      expect(find.text('asha'), findsNothing);
      // One request left.
      expect(
        find.descendant(of: find.byType(Tab), matching: find.text('1')),
        findsOneWidget,
      );
      await openTab(tester, 'Friends');
      expect(find.text('asha'), findsOneWidget);
    });

    testWidgets('decline and cancel remove the request', (tester) async {
      await pump(tester);
      await openTab(tester, 'Requests');
      await tester.tap(find.byTooltip('Decline dev'));
      await tester.pumpAndSettle();
      expect(friends.removed, ['f-dev']);
      expect(find.text('dev'), findsNothing);

      await openTab(tester, 'Sent');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(friends.removed, ['f-dev', 'f-vivek']);
      expect(find.text('No sent requests'), findsOneWidget);
    });

    testWidgets('unfriend asks first', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('More for mehul'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unfriend'));
      await tester.pumpAndSettle();
      expect(find.text('Unfriend mehul?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(friends.removed, isEmpty);

      await tester.tap(find.byTooltip('More for mehul'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unfriend'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Unfriend'));
      await tester.pumpAndSettle();
      expect(friends.removed, ['f-mehul']);
      expect(find.text('mehul'), findsNothing);
    });

    testWidgets('a failed action shows a friendly message', (tester) async {
      await pump(tester);
      friends.error = AppFailure.network;
      await openTab(tester, 'Requests');
      await tester.tap(find.text('Accept').first);
      await tester.pump();
      await tester.pump();
      expect(find.text(AppFailure.network.message), findsOneWidget);
      expect(find.text('asha'), findsOneWidget);
    });

    testWidgets('empty tabs explain themselves', (tester) async {
      friends = FakeFriendRepository();
      await pump(tester);
      expect(find.text('No friends yet'), findsOneWidget);
      await openTab(tester, 'Requests');
      expect(find.text('No requests'), findsOneWidget);
    });

    testWidgets('load error shows Retry', (tester) async {
      friends.watchError = AppFailure.network;
      await pump(tester);
      expect(find.text("Couldn't load friends"), findsOneWidget);
      friends.watchError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('mehul'), findsOneWidget);
    });

    testWidgets('blocked riders are hidden', (tester) async {
      safety.blocked = {'mehul', 'asha'};
      await pump(tester);
      expect(find.text('mehul'), findsNothing);
      expect(find.text('kinjal'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Tab), matching: find.text('1')),
        findsOneWidget,
      );
    });

    testWidgets('live updates: a new request appears', (tester) async {
      await pump(tester);
      friends.entries = [
        ...friends.entries,
        _entry('riya', accepted: false, incoming: true),
      ];
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(Tab), matching: find.text('3')),
        findsOneWidget,
      );
    });

    testWidgets('tapping a friend opens the chat', (tester) async {
      await pump(tester);
      await tester.tap(find.text('kinjal'));
      await tester.pumpAndSettle();
      expect(find.byType(DmScreen), findsOneWidget);
      expect(find.text('Say kem cho to kinjal'), findsOneWidget);
    });

    testWidgets('fits 360x640 at 1.3x on every tab', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      friends.entries = [
        ...friends.entries,
        _entry('a_really_long_nickname', accepted: false, incoming: true),
      ];
      await pump(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await openTab(tester, 'Requests');
      expect(tester.takeException(), isNull);
      await openTab(tester, 'Sent');
      expect(tester.takeException(), isNull);
    });

    testWidgets('home button shows the request count', (tester) async {
      await pump(
        tester,
        home: Scaffold(appBar: AppBar(actions: const [FriendsButton()])),
      );
      expect(find.byTooltip('Friends, 2 new requests'), findsOneWidget);
      await tester.tap(find.byType(FriendsButton));
      await tester.pumpAndSettle();
      expect(find.byType(FriendsScreen), findsOneWidget);
    });
  });
}
