import 'package:flutter/foundation.dart';

/// A player's mark.
enum Mark {
  x('X'),
  o('O');

  const Mark(this.symbol);
  final String symbol;

  Mark get other => this == x ? o : x;

  static Mark? fromSymbol(Object? s) => switch (s) {
    'X' => x,
    'O' => o,
    _ => null,
  };
}

enum GameStatus {
  /// Waiting for the second player.
  waiting,
  playing,
  done;

  static GameStatus fromName(Object? name) => GameStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => GameStatus.done,
  );
}

/// How a finished game ended.
enum EndReason {
  line,
  draw,

  /// A player left.
  left,

  /// A player was silent for 60 seconds on their turn.
  timeout;

  static EndReason? fromName(Object? name) =>
      EndReason.values.where((r) => r.name == name).firstOrNull;
}

/// One tic-tac-toe game, exactly as the server has it. The server decides
/// every result; this only reads it.
@immutable
class Game {
  const Game({
    required this.id,
    required this.xUser,
    required this.board,
    required this.turn,
    required this.status,
    required this.updatedAt,
    this.oUser,
    this.invited,
    this.winner,
    this.isDraw = false,
    this.winLine = const [],
    this.endReason,
    this.rematchId,
  });

  factory Game.fromMap(Map<String, dynamic> map) {
    final board = (map['board'] as String?) ?? '';
    final line = map['win_line'];
    return Game(
      id: map['id'] as String,
      xUser: map['x_user'] as String,
      oUser: map['o_user'] as String?,
      invited: map['invited'] as String?,
      board: [
        for (var i = 0; i < cells; i++)
          i < board.length ? Mark.fromSymbol(board[i]) : null,
      ],
      turn: Mark.fromSymbol(map['turn']) ?? Mark.x,
      winner: Mark.fromSymbol(map['winner']),
      isDraw: map['winner'] == 'draw',
      winLine: line is List
          ? [
              for (final c in line)
                if (c is int) c,
            ]
          : const [],
      status: GameStatus.fromName(map['status']),
      endReason: EndReason.fromName(map['end_reason']),
      rematchId: map['rematch_id'] as String?,
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
    );
  }

  static const int cells = 9;

  final String id;
  final String xUser;

  /// Null while waiting for a second player.
  final String? oUser;

  /// The friend who may join a friend game.
  final String? invited;

  /// Cells 0-8, row by row; null is empty.
  final List<Mark?> board;
  final Mark turn;
  final Mark? winner;
  final bool isDraw;

  /// The three winning cells.
  final List<int> winLine;
  final GameStatus status;
  final EndReason? endReason;

  /// The rematch someone asked for.
  final String? rematchId;
  final DateTime updatedAt;

  bool get isOver => status == GameStatus.done;

  /// My mark, or null if I'm not playing.
  Mark? markOf(String? userId) => userId == null
      ? null
      : userId == xUser
      ? Mark.x
      : userId == oUser
      ? Mark.o
      : null;

  /// The other player (or the invited friend while waiting).
  String? opponentOf(String? userId) =>
      userId == xUser ? (oUser ?? invited) : xUser;

  bool isMyTurn(String? userId) =>
      status == GameStatus.playing && markOf(userId) == turn;

  @override
  bool operator ==(Object other) =>
      other is Game &&
      other.id == id &&
      other.xUser == xUser &&
      other.oUser == oUser &&
      other.invited == invited &&
      listEquals(other.board, board) &&
      other.turn == turn &&
      other.winner == winner &&
      other.isDraw == isDraw &&
      listEquals(other.winLine, winLine) &&
      other.status == status &&
      other.endReason == endReason &&
      other.rematchId == rematchId &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    Object.hashAll(board),
    turn,
    winner,
    status,
    rematchId,
    updatedAt,
  );
}
