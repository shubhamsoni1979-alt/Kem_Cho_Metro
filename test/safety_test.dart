import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/core/utils/word_filter.dart';
import 'package:kem_cho_metro/features/auth/data/profile.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/checkin/data/checkin_snapshot.dart';
import 'package:kem_cho_metro/features/checkin/providers/checkin_providers.dart';
import 'package:kem_cho_metro/features/home/data/map_presence.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';
import 'package:kem_cho_metro/features/home/providers/map_providers.dart';
import 'package:kem_cho_metro/features/home/providers/timetable_providers.dart';
import 'package:kem_cho_metro/features/ride/data/chat_message.dart';
import 'package:kem_cho_metro/features/ride/data/chat_repository.dart';
import 'package:kem_cho_metro/features/ride/data/ride_failure.dart';
import 'package:kem_cho_metro/features/ride/data/ride_repository.dart';
import 'package:kem_cho_metro/features/ride/data/ride_session.dart';
import 'package:kem_cho_metro/features/ride/providers/chat_providers.dart';
import 'package:kem_cho_metro/features/ride/providers/ride_providers.dart';
import 'package:kem_cho_metro/features/ride/screens/ride_room_screen.dart';
import 'package:kem_cho_metro/features/safety/data/report_reason.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

void main() {
  final timetable = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('WordFilter', () {
    test('catches common tricks in every language', () {
      for (final text in [
        'fuck',
        'FUUUUCK off',
        'f u c k you',
        'sh!t',
        '5h1t',
        'you motherfuckerrr',
        'tu chutiya hai',
        'MaDaRcHoD',
        'xxmadarchodxx',
        'b h o s d i k e',
        'तू चूतिया है',
        'તું ચૂતિયા છે',
        'nigger',
      ]) {
        expect(WordFilter.containsBlocked(text), isTrue, reason: text);
      }
    });

    test('lets everyday messages through', () {
      for (final text in [
        'Kem cho! Going to Kalupur',
        'class assessment at 5',
        'Scunthorpe',
        'cocktail party',
        'shitake soup',
        'Niger river',
        'chod do yaar',
        'Bhai, train late hai',
        'કેમ છો?',
        'नमस्ते',
      ]) {
        expect(WordFilter.containsBlocked(text), isFalse, reason: text);
      }
    });

    test('spots links', () {
      expect(WordFilter.containsLink('see www.site.com'), isTrue);
      expect(WordFilter.containsLink('https://x.y'), isTrue);
      expect(WordFilter.containsLink('kemcho.in'), isTrue);
      expect(WordFilter.containsLink('Kalupur at 5.30'), isFalse);
      expect(WordFilter.containsLink('e.g. fine'), isFalse);
    });

    test('messageProblem: words always, links only for new accounts', () {
      expect(messageProblem('hi', isNewAccount: true), isNull);
      expect(messageProblem('fuck', isNewAccount: false), isNotNull);
      expect(messageProblem('www.a.com', isNewAccount: false), isNull);
      expect(messageProblem('www.a.com', isNewAccount: true), isNotNull);
    });
  });

  group('data', () {
    test('server codes map to friendly messages', () {
      AppFailure mapError(Object e) => SupabaseChatRepository.mapError(e);
      expect(
        mapError(const PostgrestException(message: 'blocked_words')),
        SupabaseChatRepository.blockedWords,
      );
      expect(
        mapError(const PostgrestException(message: 'links_not_allowed')),
        SupabaseChatRepository.noLinks,
      );
      expect(
        mapError(const PostgrestException(message: 'banned')),
        SupabaseChatRepository.banned,
      );
      expect(
        SupabaseRideRepository.mapFunctionError(403, {'error': 'banned'}),
        RideFailure.banned,
      );
    });

    test('report reasons use the database codes', () {
      expect(ReportReason.values.map((r) => r.code), [
        'abuse',
        'spam',
        'sexual',
        'threat',
        'other',
      ]);
      expect(ReportReason.abuse.label, 'Abuse or hate');
    });

    test('accounts are new for 24 hours', () {
      final now = DateTime(2026, 12, 18, 12);
      Profile at(DateTime? created) =>
          Profile(id: 'x', name: 'x', avatarSeed: 0, createdAt: created);
      expect(at(now.subtract(const Duration(hours: 23))).isNewAt(now), isTrue);
      expect(at(now.subtract(const Duration(hours: 25))).isNewAt(now), isFalse);
      expect(at(null).isNewAt(now), isTrue);
    });
  });

  test('blocked riders vanish from Who is here at once', () async {
    final checkins = FakeCheckinRepository()
      ..snapshot = CheckinSnapshot(
        countsByStationId: const {1: 3},
        myStationId: 1,
        ridersHere: [
          for (final n in ['asha', 'vivek'])
            MapRider(id: n, name: n, avatar: AvatarConfig.fromSeed(1)),
        ],
      );
    final safety = FakeSafetyRepository()..blocked = {'asha'};
    final container = ProviderContainer(
      overrides: [
        timetableProvider.overrideWith((ref) => timetable),
        checkinRepositoryProvider.overrideWithValue(checkins),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        safetyRepositoryProvider.overrideWithValue(safety),
      ],
    );
    addTearDown(container.dispose);
    container.listen(mapPresenceProvider, (_, _) {});
    await container.read(timetableProvider.future);
    await container.read(checkinSnapshotProvider.future);
    await container.read(blockedUsersProvider.future);
    final riders = container.read(mapPresenceProvider).value!.ridersHere;
    expect(riders.map((r) => r.name), ['vivek']);
  });

  group('ride room safety', () {
    late DateTime now;
    late FakeChatRepository chat;
    late FakeSafetyRepository safety;
    late FakeProfileRepository profiles;

    setUp(() {
      now = DateTime(2026, 12, 18, 8);
      chat = FakeChatRepository()
        ..messages = [
          ChatMessage(
            id: '2',
            userId: 'vivek',
            senderName: 'vivek',
            avatar: AvatarConfig.fromSeed(2),
            body: 'Going till Gheekanta',
            createdAt: now.subtract(const Duration(minutes: 1)),
          ),
          ChatMessage(
            id: '1',
            userId: 'asha',
            senderName: 'asha',
            avatar: AvatarConfig.fromSeed(1),
            body: 'Kem cho!',
            createdAt: now.subtract(const Duration(minutes: 2)),
          ),
        ];
      safety = FakeSafetyRepository();
      profiles = FakeProfileRepository();
    });

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final rides = FakeRideRepository()
        ..active = RideSession(
          stationId: 1,
          expiresAt: now.add(const Duration(minutes: 40)),
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            timetableProvider.overrideWith((ref) => timetable),
            rideRepositoryProvider.overrideWithValue(rides),
            chatRepositoryProvider.overrideWithValue(chat),
            profileRepositoryProvider.overrideWithValue(profiles),
            safetyRepositoryProvider.overrideWithValue(safety),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RideRoomScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
    }

    testWidgets('blocked words: instant warning, send stays off', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField), 'tu chutiya hai');
      await tester.pump();
      expect(
        find.text("That message has words that aren't allowed."),
        findsOneWidget,
      );
      final send = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.send_rounded),
      );
      expect(send.onPressed, isNull);
      expect(chat.sent, isEmpty);
    });

    testWidgets('new accounts: no links, one message every 3 seconds', (
      tester,
    ) async {
      profiles.profile = Profile(
        id: 'me',
        name: 'rider_1',
        avatarSeed: 4,
        createdAt: now.subtract(const Duration(hours: 1)),
      );
      await pump(tester);
      await tester.enterText(find.byType(TextField), 'join kemcho.in');
      await tester.pump();
      expect(
        find.text("New accounts can't share links in the first 24 hours."),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'one');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'two');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump(const Duration(seconds: 1));
      expect(chat.sent, ['one']);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(chat.sent, ['one', 'two']);
    });

    testWidgets('report: pick a reason, the message hides for me', (
      tester,
    ) async {
      await pump(tester);
      await tester.longPress(find.text('Kem cho!'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report asha'));
      await tester.pumpAndSettle();
      expect(find.text('Abuse or hate'), findsOneWidget);

      await tester.tap(find.text('Spam'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Report'));
      await tester.pumpAndSettle();
      expect(safety.reports, [('asha', '1', ReportReason.spam)]);
      expect(find.text("Thanks for reporting. We'll review it."), findsOne);
      expect(find.text('Kem cho!'), findsNothing);
      expect(find.text('Going till Gheekanta'), findsOneWidget);
    });

    testWidgets('block: confirm, then their messages disappear', (
      tester,
    ) async {
      await pump(tester);
      await tester.longPress(find.text('Kem cho!'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block asha'));
      await tester.pumpAndSettle();
      expect(find.text('Block asha?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Block'));
      await tester.pumpAndSettle();
      expect(safety.blocked, {'asha'});
      expect(find.text('asha is blocked.'), findsOneWidget);
      expect(find.text('Kem cho!'), findsNothing);
      expect(find.text('Going till Gheekanta'), findsOneWidget);
    });

    testWidgets('cancelling block changes nothing', (tester) async {
      await pump(tester);
      await tester.longPress(find.text('Kem cho!'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block asha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(safety.blocked, isEmpty);
      expect(find.text('Kem cho!'), findsOneWidget);
    });
  });
}
