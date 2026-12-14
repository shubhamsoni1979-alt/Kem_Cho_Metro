import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/core/utils/uuid.dart';
import 'package:kem_cho_metro/core/widgets/app_avatar.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/ride/data/chat_message.dart';
import 'package:kem_cho_metro/features/ride/data/chat_repository.dart';
import 'package:kem_cho_metro/features/ride/data/ride_session.dart';
import 'package:kem_cho_metro/features/ride/providers/chat_providers.dart';
import 'package:kem_cho_metro/features/ride/providers/ride_providers.dart';
import 'package:kem_cho_metro/features/ride/screens/ride_room_screen.dart';
import 'package:kem_cho_metro/features/ride/widgets/chat_message_row.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kem_cho_metro/features/engagement/providers/engagement_providers.dart';

import 'fakes.dart';

final DateTime _t0 = DateTime(2026, 12, 16, 7, 50);

ChatMessage _msg(String id, String user, String body, {int minute = 0}) =>
    ChatMessage(
      id: id,
      userId: user,
      senderName: user,
      avatar: AvatarConfig.fromSeed(user.length),
      body: body,
      createdAt: _t0.add(Duration(minutes: minute)),
    );

void main() {
  final timetable = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('data', () {
    test('server errors become friendly messages', () {
      AppFailure map(Object e) => SupabaseChatRepository.mapError(e);
      expect(
        map(const PostgrestException(message: 'rate_limited', code: 'P0001')),
        SupabaseChatRepository.tooFast,
      );
      expect(
        map(const PostgrestException(message: 'rls', code: '42501')),
        SupabaseChatRepository.noRide,
      );
      expect(map(Exception('boom')), AppFailure.unknown);
    });

    test('a row without a custom avatar uses the seed', () {
      final m = ChatMessage.fromMap(const {
        'id': 'x',
        'user_id': 'u',
        'sender_name': 'asha',
        'avatar_seed': 3,
        'avatar': null,
        'body': 'hi',
        'created_at': '2026-12-16T02:30:00Z',
      });
      expect(m.avatar, AvatarConfig.fromSeed(3));
      expect(m.status, SendStatus.sent);
    });

    test('kinds and voice meta read safely', () {
      expect(MessageKind.fromName('sticker'), MessageKind.sticker);
      expect(MessageKind.fromName('gif'), MessageKind.text);
      final v = VoiceMeta.fromMap(const {
        'duration_ms': 12000,
        'bars': [0.2, 2, 'x', -1],
      });
      expect(v.duration, const Duration(seconds: 12));
      expect(v.bars, [0.2, 1.0, 0.0]);
      expect(VoiceMeta.fromMap(const {}).duration, Duration.zero);
    });

    test('uuidV4 looks like a UUID and does not repeat', () {
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final ids = {for (var i = 0; i < 200; i++) uuidV4()};
      expect(ids, hasLength(200));
      expect(ids.every(pattern.hasMatch), isTrue);
    });
  });

  group('RideRoomScreen chat', () {
    late DateTime now;
    late FakeRideRepository rides;
    late FakeChatRepository chat;

    setUp(() {
      now = DateTime(2026, 12, 16, 8, 0);
      rides = FakeRideRepository()
        ..active = RideSession(
          stationId: 1,
          expiresAt: now.add(const Duration(minutes: 45)),
        );
      chat = FakeChatRepository();
    });

    Future<void> pump(
      WidgetTester tester, {
      Size? size,
      ThemeData? theme,
    }) async {
      tester.view.physicalSize = size ?? const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            timetableProvider.overrideWith((ref) => timetable),
            rideRepositoryProvider.overrideWithValue(rides),
            chatRepositoryProvider.overrideWithValue(chat),
            safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
            engagementRepositoryProvider.overrideWithValue(
              FakeEngagementRepository(),
            ),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: theme ?? AppTheme.light,
            home: const RideRoomScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
    }

    Future<void> type(WidgetTester tester, String text) =>
        tester.enterText(find.byType(TextField), text);

    testWidgets('shows messages, grouped by sender, newest at the bottom', (
      tester,
    ) async {
      chat.messages = [
        _msg('3', 'vivek', 'Going till Gheekanta', minute: 2),
        _msg('2', 'asha', 'Packed today', minute: 1),
        _msg('1', 'asha', 'Kem cho!'),
      ];
      await pump(tester);
      expect(find.textContaining('Icebreaker: '), findsOne);
      expect(find.text('ASHA'), findsOneWidget); // one label for the run
      expect(find.text('VIVEK'), findsOneWidget);
      final newest = tester.getCenter(find.text('Going till Gheekanta'));
      final oldest = tester.getCenter(find.text('Kem cho!'));
      expect(newest.dy, greaterThan(oldest.dy));
    });

    testWidgets('empty room invites a hello', (tester) async {
      await pump(tester);
      expect(find.text('No messages yet'), findsOneWidget);
    });

    testWidgets('send: disabled when empty, sending state, then cleared', (
      tester,
    ) async {
      chat.gate = Completer<void>();
      await pump(tester);
      // Empty box: the mic shows instead of send.
      expect(find.byTooltip('Send'), findsNothing);
      expect(find.byTooltip('Voice note'), findsOneWidget);

      await type(tester, '  ');
      await tester.pump();
      expect(find.byTooltip('Send'), findsNothing);

      await type(tester, 'Kem cho, all!');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.text('Kem cho, all!'), findsOneWidget);
      expect(find.text('Sending…'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );

      chat.gate!.complete();
      await tester.pump();
      await tester.pump();
      expect(chat.sent, ['Kem cho, all!']);
      expect(find.text('Sending…'), findsNothing);
      expect(find.text('Kem cho, all!'), findsOneWidget); // not doubled
    });

    testWidgets('failed send shows Retry, which sends again', (tester) async {
      chat.sendError = SupabaseChatRepository.tooFast;
      await pump(tester);
      await type(tester, 'hello');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Not sent. Tap to retry.'), findsOneWidget);

      chat.sendError = null;
      await tester.tap(find.text('hello'));
      await tester.pump(const Duration(seconds: 1)); // client debounce
      await tester.pump();
      expect(chat.sent, ['hello']);
      expect(find.text('Not sent. Tap to retry.'), findsNothing);
    });

    testWidgets('messages from others arrive live', (tester) async {
      await pump(tester);
      chat.receive(_msg('9', 'asha', 'Anyone at Kalupur?'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Anyone at Kalupur?'), findsOneWidget);
    });

    testWidgets('long press on others opens Report and Block', (tester) async {
      chat.messages = [_msg('1', 'asha', 'Kem cho!')];
      await pump(tester);
      await tester.longPress(find.text('Kem cho!'));
      await tester.pumpAndSettle();
      expect(find.text('Report asha'), findsOneWidget);
      expect(find.text('Block asha'), findsOneWidget);
    });

    testWidgets('no session: the room is not read', (tester) async {
      rides.active = null;
      await pump(tester);
      expect(chat.watchCalls, 0);
      expect(find.text("I'm on the metro"), findsOneWidget);
    });

    testWidgets('when the ride ends, messages clear and input locks', (
      tester,
    ) async {
      rides.active = RideSession(
        stationId: 1,
        expiresAt: now.add(const Duration(minutes: 1)),
      );
      chat.messages = [_msg('1', 'asha', 'Kem cho!')];
      await pump(tester);
      expect(find.text('Kem cho!'), findsOneWidget);

      now = now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(find.text('Your ride ended. Messages are cleared.'), findsOne);
      expect(find.text('Kem cho!'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('load error shows Retry', (tester) async {
      chat.watchError = AppFailure.network;
      await pump(tester);
      expect(find.text("Couldn't load messages"), findsOneWidget);

      chat.watchError = null;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(find.text('No messages yet'), findsOneWidget);
    });

    testWidgets('100 messages: builds only what is visible and scrolls', (
      tester,
    ) async {
      chat.messages = [
        for (var i = 99; i >= 0; i--)
          _msg('$i', i.isEven ? 'asha' : 'vivek', 'message $i', minute: i),
      ];
      await pump(tester);
      expect(
        find.byType(ChatMessageRow).evaluate().length,
        lessThan(chat.messages.length),
      );
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 2000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits 360x640 at 1.3x with long messages', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      chat.messages = [
        _msg('2', 'a_really_long_nickname', 'x' * 300, minute: 1),
        _msg('1', 'asha', 'Kem cho! ' * 20),
      ];
      await pump(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    });

    testWidgets('labels: ME for mine, uppercase names for others', (
      tester,
    ) async {
      chat.messages = [
        _msg('2', 'me', 'Same here', minute: 1),
        _msg('1', 'asha', 'Kem cho!'),
      ];
      await pump(tester);
      expect(find.text('ME'), findsOneWidget);
      expect(find.text('ASHA'), findsOneWidget);
    });

    testWidgets('sticker button sends my avatar for everyone', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Send my avatar sticker'));
      await tester.pump();
      await tester.pump();
      expect(chat.sent, ['[sticker]']);
      expect(find.bySemanticsLabel('You: sent a sticker'), findsOneWidget);
      final sticker = tester.widget<AppAvatar>(
        find.descendant(
          of: find.byType(ChatMessageRow),
          matching: find.byType(AppAvatar),
        ),
      );
      expect(sticker.size, AppAvatarSize.sticker);
    });

    testWidgets('voice notes show a row; play says coming soon', (
      tester,
    ) async {
      chat.messages = [
        ChatMessage(
          id: 'v',
          userId: 'asha',
          senderName: 'asha',
          avatar: AvatarConfig.fromSeed(1),
          body: '',
          kind: MessageKind.voice,
          meta: const {
            'duration_ms': 12000,
            'bars': [0.2, 0.8, 0.5],
          },
          createdAt: _t0,
        ),
      ];
      await pump(tester);
      expect(find.text('1x'), findsOneWidget);
      expect(find.text('00:12'), findsOneWidget);
      await tester.tap(find.byTooltip('Play'));
      await tester.pump();
      expect(find.text('Playing voice notes is coming soon.'), findsOneWidget);
    });

    testWidgets('camera, mic and plus are placeholders', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Camera'));
      await tester.pump();
      expect(find.text('Camera is coming soon.'), findsOneWidget);
      await tester.tap(find.byTooltip('Voice note'));
      await tester.pump();
      expect(find.text('Voice notes is coming soon.'), findsOneWidget);
      expect(chat.sent, isEmpty);
    });

    testWidgets('scrolled up: new messages keep my place and show a button', (
      tester,
    ) async {
      chat.messages = [
        for (var i = 59; i >= 0; i--)
          _msg('$i', i.isEven ? 'asha' : 'vivek', 'message $i', minute: i),
      ];
      await pump(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await tester.pumpAndSettle();
      final reading = find.text('message 45');
      expect(reading, findsOneWidget);
      final before = tester.getTopLeft(reading);

      chat.receive(_msg('new', 'asha', 'brand new', minute: 70));
      await tester.pump();
      await tester.pump();
      expect(tester.getTopLeft(reading), before);
      expect(find.text('1 new message'), findsOneWidget);

      await tester.tap(find.text('1 new message'));
      await tester.pumpAndSettle();
      expect(find.text('brand new'), findsOneWidget);
      expect(find.text('1 new message'), findsNothing);
    });

    testWidgets('at the bottom: new messages just appear', (tester) async {
      chat.messages = [_msg('1', 'asha', 'Kem cho!')];
      await pump(tester);
      chat.receive(_msg('2', 'vivek', 'Hello', minute: 1));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(find.textContaining('new message'), findsNothing);
    });

    testWidgets('dark mode renders the chat without errors', (tester) async {
      chat.messages = [
        _msg('2', 'me', 'Same here', minute: 1),
        _msg('1', 'asha', 'Kem cho!'),
      ];
      await pump(tester, theme: AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.text('ME'), findsOneWidget);
    });
  });
}
