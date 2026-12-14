import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_failure.dart';
import 'location_source.dart';
import 'ride_failure.dart';
import 'ride_session.dart';

/// Ride sessions. Only the start-ride Edge Function can create one; the app
/// reads its own session.
abstract interface class RideRepository {
  /// My open session, or null.
  Future<RideSession?> fetchActive();

  /// Checks my location on the server and opens a 45-minute session.
  /// Throws a [RideFailure] with a friendly message.
  Future<RideSession> startRide();
}

class SupabaseRideRepository implements RideRepository {
  const SupabaseRideRepository(this._client, this._location);

  final SupabaseClient _client;
  final LocationSource _location;

  @override
  Future<RideSession?> fetchActive() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw RideFailure.signedOut;
    try {
      final row = await _client
          .from('ride_sessions')
          .select('station, expires_at')
          .eq('user_id', userId)
          .gt('expires_at', DateTime.now().toUtc().toIso8601String())
          .maybeSingle();
      return row == null ? null : RideSession.fromMap(row);
    } on Object {
      throw AppFailure.unknown;
    }
  }

  @override
  Future<RideSession> startRide() async {
    final reading = await _location.current();
    try {
      final response = await _client.functions.invoke(
        'start-ride',
        body: reading.toMap(),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) throw AppFailure.unknown;
      return RideSession.fromMap(data);
    } on FunctionException catch (error) {
      throw mapFunctionError(error.status, error.details);
    } on AppFailure {
      rethrow;
    } on Object {
      throw AppFailure.unknown;
    }
  }

  /// Turns the function's `{error: code}` reply into a friendly failure.
  @visibleForTesting
  static AppFailure mapFunctionError(int status, Object? details) {
    var body = details;
    if (body is String) {
      try {
        body = jsonDecode(body);
      } on FormatException {
        body = null;
      }
    }
    final code = body is Map ? body['error'] : null;
    return switch (code) {
      'too_far' => RideFailure.tooFar,
      'mocked_location' => RideFailure.mocked,
      'low_accuracy' => RideFailure.lowAccuracy,
      'rate_limited' => RideFailure.rateLimited,
      'not_configured' => RideFailure.notReady,
      'not_signed_in' => RideFailure.signedOut,
      'banned' => RideFailure.banned,
      _ => status == 401 ? RideFailure.signedOut : AppFailure.unknown,
    };
  }
}
