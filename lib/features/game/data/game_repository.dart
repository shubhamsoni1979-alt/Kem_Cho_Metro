import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import '../../home/data/map_presence.dart';
import '../../checkin/data/checkin_snapshot.dart';
import '../../auth/data/profile.dart';
import 'game.dart';

/// Tic-tac-toe. Every change is a database function that checks the rules
/// (whose turn, empty cell, game state) and decides the result.
abstract interface class GameRepository {
  /// Joins or opens a game: with a random rider on a ride when [friendId]
  /// is null, otherwise with that friend.
  Future<Game> findMatch({String? friendId});

  /// The game, live.
  Stream<Game> watchGame(String gameId);

  /// Open friend games that invite me, live.
  Stream<List<Game>> watchInvites();

  Future<Game> playMove(String gameId, int cell);

  /// Ends my part: an open game is removed, a running one goes to the
  /// other player.
  Future<void> leave(String gameId);

  /// Wins a game whose opponent was silent for 60 seconds on their turn.
  Future<Game> claimTimeout(String gameId);

  /// Opens a rematch, or joins the one the other player opened.
  Future<Game> rematch(String gameId);

  /// The other player's public profile.
  Future<MapRider> fetchRider(String userId);
}

class SupabaseGameRepository implements GameRepository {
  const SupabaseGameRepository(this._client);

  final SupabaseClient _client;

  static const AppFailure noRide = AppFailure(
    'Start your ride first to play with riders on your train.',
  );
  static const AppFailure ridingQuietly = AppFailure(
    'Ride quietly is on. Turn it off in Settings to play with other riders.',
  );
  static const AppFailure notFriends = AppFailure(
    'You can only play with friends here.',
  );
  static const AppFailure notYourTurn = AppFailure("It's not your turn yet.");
  static const AppFailure cellTaken = AppFailure('That square is taken.');
  static const AppFailure gameOver = AppFailure('This game is over.');
  static const AppFailure tooEarly = AppFailure(
    'Give them a few more seconds.',
  );
  static const AppFailure banned = AppFailure(
    'Your account is suspended, so you can’t play.',
  );
  static const AppFailure noGame = AppFailure('This game is no longer open.');

  @override
  Future<Game> findMatch({String? friendId}) =>
      _call('find_match', friendId == null ? const {} : {'p_friend': friendId});

  @override
  Stream<Game> watchGame(String gameId) => _client
      .from('games')
      .stream(primaryKey: ['id'])
      .eq('id', gameId)
      .where((rows) => rows.isNotEmpty)
      .map((rows) => Game.fromMap(rows.first))
      .handleError((Object error) => throw mapError(error));

  @override
  Stream<List<Game>> watchInvites() {
    final me = _client.auth.currentUser?.id;
    if (me == null) return Stream.value(const []);
    return _client
        .from('games')
        .stream(primaryKey: ['id'])
        .eq('invited', me)
        .map(
          (rows) => [
            for (final row in rows)
              if (row['status'] == 'waiting' && row['x_user'] != me)
                Game.fromMap(row),
          ],
        )
        .handleError((Object error) => throw mapError(error));
  }

  @override
  Future<Game> playMove(String gameId, int cell) =>
      _call('play_move', {'p_game': gameId, 'p_cell': cell});

  @override
  Future<void> leave(String gameId) async {
    try {
      await _client.rpc<void>('leave_game', params: {'p_game': gameId});
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<Game> claimTimeout(String gameId) =>
      _call('claim_timeout', {'p_game': gameId});

  @override
  Future<Game> rematch(String gameId) => _call('rematch', {'p_game': gameId});

  @override
  Future<MapRider> fetchRider(String userId) async {
    try {
      final row = await _client
          .from('profiles')
          .select(Profile.columns)
          .eq('id', userId)
          .single();
      return CheckinSnapshot.riderFromMap(row);
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  Future<Game> _call(String function, Map<String, dynamic> params) async {
    try {
      final row = await _client.rpc<Map<String, dynamic>>(
        function,
        params: params,
      );
      return Game.fromMap(row);
    } on Object catch (error) {
      throw mapError(error);
    }
  }

  @visibleForTesting
  static AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      final m = error.message;
      if (m.contains('no_ride')) return noRide;
      if (m.contains('riding_quietly')) return ridingQuietly;
      if (m.contains('not_friends') || m.contains('blocked')) return notFriends;
      if (m.contains('not_your_turn')) return notYourTurn;
      if (m.contains('cell_taken')) return cellTaken;
      if (m.contains('game_over') || m.contains('not_over')) return gameOver;
      if (m.contains('too_early')) return tooEarly;
      if (m.contains('banned')) return banned;
      if (m.contains('no_game')) return noGame;
    }
    return AppFailure.unknown;
  }
}
