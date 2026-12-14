import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/dm/data/dm_repository.dart';
import 'package:kem_cho_metro/features/dm/providers/dm_providers.dart';
import 'package:kem_cho_metro/features/dm/screens/dm_screen.dart';
import 'package:kem_cho_metro/features/home/data/map_presence.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/ride/data/chat_message.dart';
import 'package:kem_cho_metro/features/ride/widgets/chat_message_row.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

final DateTime _t0 = DateTime(2026, 12, 19, 7);

final MapRider _friend = MapRider(
  id: 'kinjal',
  name: 'kinjal',
  avatar: AvatarConfig.fromSeed(7),
  friendStatus: FriendStatus.friends,
);

/// A row as the repository returns it: no sender name.
ChatMessage _row(String id, String user, String body, {int minute = 0}) =>
    ChatMessage(
      id: id,
      userId: user,
      senderName: '',
      avatar: AvatarConfig.fromSeed(0),
      body: body,
      createdAt: _t0.add(Duration(minutes: minute)),
    );

/// [count] messages, alternating senders, newest first.
List<ChatMessage> _history(int count) => [
  for (var i = count - 1; i >= 0; i--)
    _row('m$i', i.isEven ? 'kinjal' : 'me', 'message $i', minute: i),
];

void main() {
  group('data', () {
    test('rows read safely, sender left for the screen', () {
      final m = SupabaseDmRepository.fromRow(const {
        'id': 'x',
        'from_user': 'u',
        'to_user': 'me',
        'kind': 'sticker',
        'meta': null,
        'body': '',
        'created_at': '2026-12-19T02:30:00Z',
      });
      expect(m.kind, MessageKind.sticker);
      expect(m.userId, 'u');
      expect(m.meta, isEmpty);
    });

    test('server errors become friendly messages', () {
      AppFailure map(Object e) => SupabaseDmRepository.mapError(e);
      expect(
        map(const PostgrestException(message: 'rate_limited', code: 'P0001')),
        SupabaseDmRepository.tooFast,
      );
      expect(
        map(const PostgrestException(message: 'rls', code: '42501')),
        SupabaseDmRepository.notFriends,
      );
      expect(map(Exception('boom')), AppFailure.unknown);
    });
  });

  group('DmScreen', () {
    late FakeDmRepository dms;
    late FakeSafetyRepository safety;

    setUp(() {
      dms = FakeDmRepository();
      safety = FakeSafetyRepository();
    });

    Future<void> pump(WidgetTester tester, {Size? size}) async {
      tester.view.physicalSize = size ?? const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(
              () => _t0.add(const Duration(hours: 1)),
            ),
            dmRepositoryProvider.overrideWithValue(dms),
            safetyRepositoryProvider.overrideWithValue(safety),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: DmScreen(friend: _friend),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> type(WidgetTester tester, String text) =>
        tester.enterText(find.byType(TextField), text);

    testWidgets('header: avatar, name, call placeholders', (tester) async {
      await pump(tester);
      expect(find.widgetWithText(AppBar, 'kinjal'), findsOneWidget);
      await tester.tap(find.byTooltip('Voice call'));
      await tester.pump();
      expect(find.text('Calling is coming soon.'), findsOneWidget);
      expect(find.byTooltip('Video call'), findsOneWidget);
    });

    testWidgets('empty chat invites a hello', (tester) async {
      await pump(tester);
      expect(find.text('Say kem cho to kinjal'), findsOneWidget);
    });

    testWidgets('history shows names: friend in caps, ME for mine', (
      tester,
    ) async {
      dms.history = _history(2);
      await pump(tester);
      expect(find.text('KINJAL'), findsOneWidget);
      expect(find.text('ME'), findsOneWidget);
      // Newest at the bottom.
      final older = tester.getTopLeft(find.text('message 0')).dy;
      final newer = tester.getTopLeft(find.text('message 1')).dy;
      expect(newer, greaterThan(older));
    });

    testWidgets('send text and stickers', (tester) async {
      await pump(tester);
      await type(tester, '  Kem cho!  ');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(dms.sent, ['Kem cho!']);
      expect(find.text('Kem cho!'), findsOneWidget);
      expect(find.text('Sending…'), findsNothing);

      // The second send waits out the 1 second gap.
      await tester.tap(find.byTooltip('Send my avatar sticker'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(dms.sent, ['Kem cho!', '[sticker]']);
    });

    testWidgets('failed send shows Retry, which sends again', (tester) async {
      dms.sendError = SupabaseDmRepository.notFriends;
      await pump(tester);
      await type(tester, 'hello');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Not sent. Tap to retry.'), findsOneWidget);
      dms.sendError = null;
      await tester.tap(find.text('Not sent. Tap to retry.'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(dms.sent, ['hello']);
      expect(find.text('Not sent. Tap to retry.'), findsNothing);
    });

    testWidgets('their messages arrive live', (tester) async {
      dms.history = _history(2);
      await pump(tester);
      dms.receive(_row('new', 'kinjal', 'On the platform!', minute: 30));
      await tester.pumpAndSettle();
      expect(find.text('On the platform!'), findsOneWidget);
    });

    testWidgets('loads 50 at a time; older ones load on scroll up', (
      tester,
    ) async {
      dms.history = _history(120);
      await pump(tester);
      expect(dms.pageRequests, [null]);
      expect(find.text('message 119'), findsOneWidget);
      // Scroll to the top of the first page.
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 4000),
        4000,
      );
      await tester.pumpAndSettle();
      expect(dms.pageRequests.length, greaterThanOrEqualTo(2));
      expect(dms.pageRequests[1], _t0.add(const Duration(minutes: 70)));
    });

    testWidgets('older page error shows Retry', (tester) async {
      dms.history = _history(120);
      dms.olderError = AppFailure.network;
      await pump(tester);
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 4000),
        4000,
      );
      await tester.pumpAndSettle();
      final retry = find.text("Couldn't load older messages. Retry");
      expect(retry, findsOneWidget);
      final asked = dms.pageRequests.length;
      dms.olderError = null;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(dms.pageRequests.length, greaterThan(asked));
      expect(retry, findsNothing);
    });

    testWidgets('load error shows Retry', (tester) async {
      dms.fetchError = AppFailure.network;
      await pump(tester);
      expect(find.text("Couldn't load messages"), findsOneWidget);
      dms.fetchError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Say kem cho to kinjal'), findsOneWidget);
    });

    testWidgets('blocked: no messages, input locked', (tester) async {
      safety.blocked = {'kinjal'};
      dms.history = _history(2);
      await pump(tester);
      expect(find.text('You blocked kinjal'), findsOneWidget);
      expect(find.byType(ChatMessageRow), findsNothing);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
    });

    testWidgets('long press offers Report and Block', (tester) async {
      dms.history = _history(1);
      await pump(tester);
      await tester.longPress(find.text('message 0'));
      await tester.pumpAndSettle();
      expect(find.text('Report kinjal'), findsOneWidget);
      expect(find.text('Block kinjal'), findsOneWidget);
    });

    testWidgets('messages up to 500 characters', (tester) async {
      await pump(tester);
      await type(tester, 'x' * 600);
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text.length, DmThread.maxLength);
    });

    testWidgets('fits 360x640 at 1.3x', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      dms.history = [
        _row('2', 'kinjal', 'x' * 500, minute: 1),
        _row('1', 'me', 'Kem cho! ' * 20),
      ];
      await pump(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark mode renders without errors', (tester) async {
      dms.history = _history(3);
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dmRepositoryProvider.overrideWithValue(dms),
            safetyRepositoryProvider.overrideWithValue(safety),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: DmScreen(friend: _friend),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ChatMessageRow), findsNWidgets(3));
    });
  });

  test('page size is 50', () => expect(DmRepository.pageSize, 50));
}
