import 'dart:async';

import '../../features/game/data/game.dart';
import '../../features/game/data/game_repository.dart';
import '../../features/home/data/map_presence.dart';
import '../models/avatar_config.dart';
import '../utils/uuid.dart';

/// An in-memory stand-in for the games functions, for the widget preview
/// and tests. It applies the same rules as the SQL (turns, empty cells,
/// wins, draws, timeouts, rematches).
///
/// [me] plays against [opponent]. With [opponentDelay] set, the opponent
/// joins after that long and then plays the first empty cell each turn.
class FakeGameServer implements GameRepository {
  FakeGameServer({
    required this.me,
    this.opponent = 'rival',
    this.opponentName = 'rival',
    this.opponentDelay,
  });

  final String me;
  final String opponent;
  final String opponentName;
  final Duration? opponentDelay;

  final Map<String, Game> _games = {};
  final StreamController<Game> _changes = StreamController<Game>.broadcast();
  final StreamController<List<Game>> _invites =
      StreamController<List<Game>>.broadcast();
  List<Game> _openInvites = const [];

  /// Set to make the next call fail.
  Object? error;
  final List<int> moves = [];
  final List<String> left = [];

  Iterable<Game> get games => _games.values;

  @override
  Future<Game> findMatch({String? friendId}) async {
    _check();
    // A friend already invited me: join their game.
    final invite = _openInvites.where((g) => g.xUser == friendId).firstOrNull;
    if (friendId != null && invite != null) {
      _openInvites = [
        for (final g in _openInvites)
          if (g.id != invite.id) g,
      ];
      _invites.add(_openInvites);
      return _save(_copy(invite, oUser: me, status: GameStatus.playing));
    }
    final opponent = friendId ?? this.opponent;
    final g = _save(
      Game(
        id: uuidV4(),
        xUser: me,
        invited: friendId,
        board: List.filled(Game.cells, null),
        turn: Mark.x,
        status: GameStatus.waiting,
        updatedAt: DateTime.now(),
      ),
    );
    final delay = opponentDelay;
    if (delay != null) Timer(delay, () => join(g.id, opponent));
    return g;
  }

  /// The opponent joins game [id].
  void join(String id, [String? user]) {
    final g = _games[id];
    if (g == null || g.status != GameStatus.waiting) return;
    _save(_copy(g, oUser: user ?? opponent, status: GameStatus.playing));
  }

  /// The opponent puts O in [cell] (or the first empty one).
  void opponentMoves(String id, [int? cell]) {
    final g = _games[id];
    if (g == null || g.status != GameStatus.playing) return;
    final mark = g.markOf(opponent);
    if (mark == null || g.turn != mark) return;
    _save(_place(g, cell ?? g.board.indexOf(null), mark));
  }

  /// The opponent leaves a running game: I win.
  void opponentLeaves(String id) {
    final g = _games[id];
    if (g == null || g.status != GameStatus.playing) return;
    _save(
      _copy(
        g,
        status: GameStatus.done,
        winner: g.markOf(me),
        endReason: EndReason.left,
      ),
    );
  }

  /// A friend invites me.
  void invite(String friendId) {
    final g = _save(
      Game(
        id: uuidV4(),
        xUser: friendId,
        invited: me,
        board: List.filled(Game.cells, null),
        turn: Mark.x,
        status: GameStatus.waiting,
        updatedAt: DateTime.now(),
      ),
    );
    _openInvites = [..._openInvites, g];
    _invites.add(_openInvites);
  }

  /// Makes the game look silent since [ago].
  void age(String id, Duration ago) {
    final g = _games[id];
    if (g != null) {
      _games[id] = _copy(g, updatedAt: DateTime.now().subtract(ago));
    }
  }

  @override
  Stream<Game> watchGame(String gameId) async* {
    final g = _games[gameId];
    if (g != null) yield g;
    yield* _changes.stream.where((g) => g.id == gameId);
  }

  @override
  Stream<List<Game>> watchInvites() async* {
    yield _openInvites;
    yield* _invites.stream;
  }

  @override
  Future<Game> playMove(String gameId, int cell) async {
    _check();
    final g = _games[gameId];
    if (g == null) throw SupabaseGameRepository.noGame;
    if (g.isOver) throw SupabaseGameRepository.gameOver;
    final mark = g.markOf(me);
    if (g.turn != mark || mark == null) {
      throw SupabaseGameRepository.notYourTurn;
    }
    if (g.board[cell] != null) throw SupabaseGameRepository.cellTaken;
    moves.add(cell);
    final next = _save(_place(g, cell, mark));
    final delay = opponentDelay;
    if (delay != null && !next.isOver) {
      Timer(delay, () => opponentMoves(gameId));
    }
    return next;
  }

  @override
  Future<void> leave(String gameId) async {
    left.add(gameId);
    final g = _games[gameId];
    if (g == null) return;
    if (g.status == GameStatus.waiting) {
      _games.remove(gameId);
    } else if (g.status == GameStatus.playing) {
      _save(
        _copy(
          g,
          status: GameStatus.done,
          winner: g.markOf(me)?.other,
          endReason: EndReason.left,
        ),
      );
    }
  }

  @override
  Future<Game> claimTimeout(String gameId) async {
    _check();
    final g = _games[gameId];
    if (g == null || g.isOver) throw SupabaseGameRepository.gameOver;
    final mark = g.markOf(me);
    final quietSince = DateTime.now().difference(g.updatedAt);
    if (g.turn == mark || quietSince < const Duration(seconds: 60)) {
      throw SupabaseGameRepository.tooEarly;
    }
    return _save(
      _copy(
        g,
        status: GameStatus.done,
        winner: mark,
        endReason: EndReason.timeout,
      ),
    );
  }

  @override
  Future<Game> rematch(String gameId) async {
    _check();
    final g = _games[gameId];
    if (g == null || !g.isOver) throw SupabaseGameRepository.gameOver;
    final existing = g.rematchId == null ? null : _games[g.rematchId];
    if (existing != null) {
      if (existing.invited == me && existing.status == GameStatus.waiting) {
        return _save(_copy(existing, oUser: me, status: GameStatus.playing));
      }
      return existing;
    }
    final other = g.opponentOf(me)!;
    final n = _save(
      Game(
        id: uuidV4(),
        xUser: me,
        invited: other,
        board: List.filled(Game.cells, null),
        turn: Mark.x,
        status: GameStatus.waiting,
        updatedAt: DateTime.now(),
      ),
    );
    _save(_copy(g, rematchId: n.id));
    final delay = opponentDelay;
    if (delay != null) Timer(delay, () => join(n.id, other));
    return n;
  }

  /// The opponent asks for a rematch of [gameId].
  void opponentRematch(String gameId) {
    final g = _games[gameId];
    if (g == null || !g.isOver) return;
    final n = _save(
      Game(
        id: uuidV4(),
        xUser: g.opponentOf(me)!,
        invited: me,
        board: List.filled(Game.cells, null),
        turn: Mark.x,
        status: GameStatus.waiting,
        updatedAt: DateTime.now(),
      ),
    );
    _save(_copy(g, rematchId: n.id));
  }

  @override
  Future<MapRider> fetchRider(String userId) async => MapRider(
    id: userId,
    name: userId == opponent ? opponentName : userId,
    avatar: AvatarConfig.fromSeed(userId.length),
  );

  void _check() {
    final e = error;
    if (e != null) {
      error = null;
      throw e;
    }
  }

  Game _save(Game g) {
    final saved = _copy(g, updatedAt: DateTime.now());
    _games[g.id] = saved;
    _changes.add(saved);
    return saved;
  }

  static const List<List<int>> _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  static Game _place(Game g, int cell, Mark mark) {
    final board = [...g.board]..[cell] = mark;
    for (final line in _lines) {
      if (board[line[0]] == mark &&
          board[line[1]] == mark &&
          board[line[2]] == mark) {
        return _copy(
          g,
          board: board,
          turn: mark.other,
          status: GameStatus.done,
          winner: mark,
          winLine: line,
          endReason: EndReason.line,
        );
      }
    }
    final full = !board.contains(null);
    return _copy(
      g,
      board: board,
      turn: mark.other,
      status: full ? GameStatus.done : GameStatus.playing,
      isDraw: full,
      endReason: full ? EndReason.draw : null,
    );
  }

  static Game _copy(
    Game g, {
    String? oUser,
    List<Mark?>? board,
    Mark? turn,
    GameStatus? status,
    Mark? winner,
    bool? isDraw,
    List<int>? winLine,
    EndReason? endReason,
    String? rematchId,
    DateTime? updatedAt,
  }) => Game(
    id: g.id,
    xUser: g.xUser,
    oUser: oUser ?? g.oUser,
    invited: g.invited,
    board: board ?? g.board,
    turn: turn ?? g.turn,
    status: status ?? g.status,
    winner: winner ?? g.winner,
    isDraw: isDraw ?? g.isDraw,
    winLine: winLine ?? g.winLine,
    endReason: endReason ?? g.endReason,
    rematchId: rematchId ?? g.rematchId,
    updatedAt: updatedAt ?? g.updatedAt,
  );
}
