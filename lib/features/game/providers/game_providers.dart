import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/profile_providers.dart';
import '../../home/data/map_presence.dart';
import '../data/game.dart';
import '../data/game_repository.dart';

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => SupabaseGameRepository(ref.watch(supabaseClientProvider)),
);

/// The game on a game screen, live. The argument is the friend to play,
/// or null for a random rider. Rematches switch to the new game. Closing
/// the screen leaves an unfinished game.
final matchProvider = AsyncNotifierProvider.autoDispose
    .family<MatchController, Game, String?>(
      MatchController.new,
      retry: (_, _) => null,
    );

class MatchController extends AsyncNotifier<Game> {
  MatchController(this.friendId);

  final String? friendId;

  late GameRepository _repo;
  StreamSubscription<Game>? _sub;

  /// The latest game, kept for leaving when the screen closes.
  Game? _current;
  bool _left = false;

  @override
  Future<Game> build() async {
    _repo = ref.watch(gameRepositoryProvider);
    ref.onDispose(() {
      _sub?.cancel();
      final game = _current;
      if (game != null && !game.isOver && !_left) {
        // Fire and forget: the screen is gone. The server ends the game
        // for the other player.
        unawaited(_repo.leave(game.id).catchError((Object _) {}));
      }
    });
    final game = await _repo.findMatch(friendId: friendId);
    _follow(game);
    return game;
  }

  void _follow(Game game) {
    _current = game;
    _sub?.cancel();
    _sub = _repo.watchGame(game.id).listen(_apply, onError: (Object _) {});
  }

  /// Takes [game] if it is the one shown and not older than what I have
  /// (live updates and replies can arrive in any order).
  void _apply(Game game) {
    final current = _current;
    if (!ref.mounted || current == null || game.id != current.id) return;
    if (game.updatedAt.isBefore(current.updatedAt)) return;
    _current = game;
    state = AsyncData(game);
  }

  Future<void> move(int cell) async {
    final game = _current;
    if (game == null) return;
    _apply(await _repo.playMove(game.id, cell));
  }

  Future<void> claimTimeout() async {
    final game = _current;
    if (game == null) return;
    _apply(await _repo.claimTimeout(game.id));
  }

  /// Opens a rematch or joins theirs, then shows the new game.
  Future<void> rematch() async {
    final game = _current;
    if (game == null) return;
    final next = await _repo.rematch(game.id);
    if (!ref.mounted) return;
    _follow(next);
    state = AsyncData(next);
  }

  /// Leaves the game (an unfinished one goes to the other player).
  Future<void> leave() async {
    final game = _current;
    _left = true;
    if (game == null || game.isOver) return;
    await _repo.leave(game.id);
  }
}

/// Moves, rematch and timeout claims for one game screen, with a loading
/// state so buttons and cells can't be tapped twice.
final gameActionProvider = AsyncNotifierProvider.autoDispose
    .family<GameAction, void, String?>(GameAction.new);

class GameAction extends ActionNotifier {
  GameAction(this.friendId);

  final String? friendId;

  MatchController get _match => ref.read(matchProvider(friendId).notifier);

  Future<bool> move(int cell) => run(() => _match.move(cell));
  Future<bool> rematch() => run(_match.rematch);
  Future<bool> claimTimeout() => run(_match.claimTimeout);
}

/// How long the other player may stay silent on their turn before I can
/// claim the win. The server checks the same limit.
const Duration opponentSilenceLimit = Duration(seconds: 60);

/// True once the other player has been silent on their turn for
/// [opponentSilenceLimit]. Any change to the game starts the wait again.
final opponentSilentProvider = NotifierProvider.autoDispose
    .family<OpponentSilence, bool, String?>(OpponentSilence.new);

class OpponentSilence extends Notifier<bool> {
  OpponentSilence(this.friendId);

  final String? friendId;

  @override
  bool build() {
    final game = ref.watch(matchProvider(friendId).select((v) => v.value));
    final me = ref.watch(myProfileProvider.select((p) => p.value?.id));
    if (game == null ||
        game.status != GameStatus.playing ||
        game.isMyTurn(me)) {
      return false;
    }
    final timer = Timer(opponentSilenceLimit, () => state = true);
    ref.onDispose(timer.cancel);
    return false;
  }
}

/// A rider's public profile (the other player).
final gameRiderProvider = FutureProvider.autoDispose.family<MapRider, String>(
  (ref, userId) => ref.watch(gameRepositoryProvider).fetchRider(userId),
  retry: (_, _) => null,
);

/// Friend games waiting for me to join, live.
final gameInvitesProvider = StreamProvider.autoDispose<List<Game>>(
  (ref) => ref.watch(gameRepositoryProvider).watchInvites(),
  retry: (_, _) => null,
);

/// Whether [friendId] has invited me to a game.
final hasGameInviteProvider = Provider.autoDispose.family<bool, String>(
  (ref, friendId) => ref.watch(
    gameInvitesProvider.select(
      (v) => (v.value ?? const []).any((g) => g.xUser == friendId),
    ),
  ),
);
