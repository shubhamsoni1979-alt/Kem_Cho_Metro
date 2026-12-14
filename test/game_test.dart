import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/debug/fake_game_server.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_spacing.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/dm/providers/dm_providers.dart';
import 'package:kem_cho_metro/features/dm/screens/dm_screen.dart';
import 'package:kem_cho_metro/features/game/data/game.dart';
import 'package:kem_cho_metro/features/game/data/game_repository.dart';
import 'package:kem_cho_metro/features/game/providers/game_providers.dart';
import 'package:kem_cho_metro/features/game/screens/game_screen.dart';
import 'package:kem_cho_metro/features/game/widgets/game_board.dart';
import 'package:kem_cho_metro/features/home/data/map_presence.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

final MapRider _kinjal = MapRider(
  id: 'kinjal',
  name: 'kinjal',
  avatar: AvatarConfig.fromSeed(7),
  friendStatus: FriendStatus.friends,
);

/// Pumps a second of frames. (The waiting spinner never settles.)
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('data', () {
    test('a games row reads into a board', () {
      final g = Game.fromMap(const {
        'id': 'g',
        'x_user': 'a',
        'o_user': 'b',
        'invited': null,
        'board': 'XXXOO....',
        'turn': 'O',
        'winner': 'X',
        'win_line': [0, 1, 2],
        'status': 'done',
        'end_reason': 'line',
        'rematch_id': null,
        'updated_at': '2026-12-20T02:30:00Z',
      });
      expect(g.board.take(5), [Mark.x, Mark.x, Mark.x, Mark.o, Mark.o]);
      expect(g.board.skip(5), everyElement(isNull));
      expect(g.winner, Mark.x);
      expect(g.winLine, [0, 1, 2]);
      expect(g.isOver, isTrue);
      expect(g.markOf('b'), Mark.o);
      expect(g.opponentOf('b'), 'a');
      expect(g.isMyTurn('b'), isFalse);
    });

    test('draws and waiting games', () {
      final draw = Game.fromMap(const {
        'id': 'g',
        'x_user': 'a',
        'board': 'XOXXOOOXX',
        'turn': 'O',
        'winner': 'draw',
        'status': 'done',
        'end_reason': 'draw',
        'updated_at': '2026-12-20T02:30:00Z',
      });
      expect(draw.isDraw, isTrue);
      expect(draw.winner, isNull);
      final waiting = Game.fromMap(const {
        'id': 'g',
        'x_user': 'a',
        'invited': 'c',
        'board': '.........',
        'turn': 'X',
        'status': 'waiting',
        'updated_at': '2026-12-20T02:30:00Z',
      });
      expect(waiting.opponentOf('a'), 'c');
      expect(waiting.isMyTurn('a'), isFalse);
    });

    test('server errors become friendly messages', () {
      AppFailure map(Object e) => SupabaseGameRepository.mapError(e);
      expect(
        map(const PostgrestException(message: 'not_your_turn', code: 'P0001')),
        SupabaseGameRepository.notYourTurn,
      );
      expect(
        map(const PostgrestException(message: 'cell_taken', code: 'P0001')),
        SupabaseGameRepository.cellTaken,
      );
      expect(
        map(const PostgrestException(message: 'no_ride', code: 'P0001')),
        SupabaseGameRepository.noRide,
      );
      expect(map(Exception('boom')), AppFailure.unknown);
    });
  });

  group('GameScreen', () {
    late FakeGameServer server;

    setUp(() => server = FakeGameServer(me: 'me', opponentName: 'vivek'));

    Future<void> pump(
      WidgetTester tester, {
      MapRider? friend,
      Size? size,
      ThemeData? theme,
    }) async {
      tester.view.physicalSize = size ?? const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gameRepositoryProvider.overrideWithValue(server),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: theme ?? AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GameScreen(friend: friend),
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await settle(tester);
    }

    String gameId() => server.games.single.id;

    Future<void> startPlaying(WidgetTester tester) async {
      await pump(tester);
      server.join(gameId());
      await settle(tester);
    }

    Finder cell(int i) =>
        find.byWidgetPredicate((w) => w is GameCell && w.index == i);

    testWidgets('waits for a rider, then the board appears', (tester) async {
      await pump(tester);
      expect(find.text('Looking for a rider...'), findsOneWidget);
      server.join(gameId());
      await settle(tester);
      expect(find.byType(GameCell), findsNWidgets(9));
      expect(find.text('Your turn'), findsOneWidget);
      expect(find.text('vivek · O'), findsOneWidget);
    });

    testWidgets('cells are 84px, 8px apart', (tester) async {
      await startPlaying(tester);
      expect(tester.getSize(cell(0)), const Size.square(AppSpacing.gameCell));
      final gap =
          tester.getTopLeft(cell(1)).dx - tester.getTopRight(cell(0)).dx;
      expect(gap, AppSpacing.gameGap);
    });

    testWidgets("my move goes to the server; then it's their turn", (
      tester,
    ) async {
      await startPlaying(tester);
      await tester.tap(cell(4));
      await settle(tester);
      expect(server.moves, [4]);
      expect(find.text("vivek's turn"), findsOneWidget);
      // Not my turn: tapping does nothing.
      await tester.tap(cell(0));
      await settle(tester);
      expect(server.moves, [4]);
      final c = tester.widget<GameCell>(cell(0));
      expect(c.onTap, isNull);
    });

    testWidgets('a refused move shows the reason', (tester) async {
      await startPlaying(tester);
      server.error = SupabaseGameRepository.notYourTurn;
      await tester.tap(cell(0));
      await tester.pump();
      await tester.pump();
      expect(find.text("It's not your turn yet."), findsOneWidget);
    });

    testWidgets('win: line highlighted, Rematch and Leave', (tester) async {
      await startPlaying(tester);
      final id = gameId();
      for (final (mine, theirs) in [(0, 3), (1, 4)]) {
        await tester.tap(cell(mine));
        await settle(tester);
        server.opponentMoves(id, theirs);
        await settle(tester);
      }
      await tester.tap(cell(2));
      await settle(tester);
      expect(find.text('You win!'), findsOneWidget);
      for (final i in [0, 1, 2]) {
        expect(tester.widget<GameCell>(cell(i)).highlighted, isTrue);
      }
      expect(tester.widget<GameCell>(cell(3)).highlighted, isFalse);
      expect(find.text('Rematch'), findsOneWidget);
      expect(find.text('Leave'), findsOneWidget);
    });

    testWidgets('they win and ask for a rematch; I accept', (tester) async {
      await startPlaying(tester);
      final id = gameId();
      for (final (mine, theirs) in [(0, 3), (1, 4), (8, 5)]) {
        await tester.tap(cell(mine));
        await settle(tester);
        server.opponentMoves(id, theirs);
        await settle(tester);
      }
      expect(find.text('vivek wins!'), findsOneWidget);
      server.opponentRematch(id);
      await settle(tester);
      expect(find.text('vivek wants a rematch!'), findsOneWidget);
      await tester.tap(find.text('Accept rematch'));
      await settle(tester);
      // The new game: vivek is X and starts.
      expect(find.text("vivek's turn"), findsOneWidget);
      expect(find.text('You · O'), findsOneWidget);
    });

    testWidgets('silent for 60 seconds: claim the win', (tester) async {
      await startPlaying(tester);
      final id = gameId();
      await tester.tap(cell(4));
      await settle(tester);
      expect(find.text('Opponent left, you win'), findsNothing);
      await tester.pump(const Duration(seconds: 55));
      expect(find.text('Opponent left, you win'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      server.age(id, const Duration(seconds: 61));
      await tester.tap(find.text('Opponent left, you win'));
      await settle(tester);
      expect(find.text('Opponent left, you win!'), findsOneWidget);
    });

    testWidgets('they leave: I win', (tester) async {
      await startPlaying(tester);
      server.opponentLeaves(gameId());
      await settle(tester);
      expect(find.text('vivek left. You win!'), findsOneWidget);
    });

    testWidgets('Leave ends the game and closes the screen', (tester) async {
      await startPlaying(tester);
      final id = gameId();
      await tester.tap(find.text('Leave'));
      await settle(tester);
      expect(find.byType(GameScreen), findsNothing);
      expect(server.left, [id]);
      expect(server.games.single.endReason, EndReason.left);
    });

    testWidgets('back while waiting cancels the open game', (tester) async {
      await pump(tester);
      await tester.pageBack();
      await settle(tester);
      expect(find.byType(GameScreen), findsNothing);
      expect(server.games, isEmpty);
    });

    testWidgets('no ride: friendly error with Retry', (tester) async {
      server.error = SupabaseGameRepository.noRide;
      await pump(tester);
      expect(find.text("Couldn't start a game"), findsOneWidget);
      expect(find.text(SupabaseGameRepository.noRide.message), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(find.text('Looking for a rider...'), findsOneWidget);
    });

    testWidgets('friend game waits for the friend by name', (tester) async {
      await pump(tester, friend: _kinjal);
      expect(find.text('Waiting for kinjal...'), findsOneWidget);
      expect(server.games.single.invited, 'kinjal');
    });

    testWidgets('fits 360x640 at 1.3x, light and dark', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      server = FakeGameServer(me: 'me', opponentName: 'a_really_long_nickname');
      await pump(tester, size: const Size(360, 640), theme: AppTheme.dark);
      server.join(gameId());
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(cell(4));
      await settle(tester);
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('friend chat', () {
    testWidgets('an invite shows a banner; Play opens the game', (
      tester,
    ) async {
      final server = FakeGameServer(
        me: 'me',
        opponent: 'kinjal',
        opponentName: 'kinjal',
      );
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gameRepositoryProvider.overrideWithValue(server),
            dmRepositoryProvider.overrideWithValue(FakeDmRepository()),
            safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: DmScreen(friend: _kinjal),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('kinjal wants to play tic-tac-toe'), findsNothing);
      expect(find.byTooltip('Play tic-tac-toe with kinjal'), findsOneWidget);
      server.invite('kinjal');
      await settle(tester);
      expect(find.text('kinjal wants to play tic-tac-toe'), findsOneWidget);
      await tester.tap(find.text('Play'));
      await settle(tester);
      expect(find.byType(GameScreen), findsOneWidget);
      // Joined their game: they are X and start.
      expect(find.text("kinjal's turn"), findsOneWidget);
    });
  });
}
