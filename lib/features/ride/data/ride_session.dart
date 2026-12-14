import 'package:flutter/foundation.dart';

/// An open ride session: the station (1-18) and when the room locks again.
@immutable
class RideSession {
  const RideSession({required this.stationId, required this.expiresAt});

  factory RideSession.fromMap(Map<String, dynamic> map) => RideSession(
    stationId: (map['station'] as num).toInt(),
    expiresAt: DateTime.parse(map['expires_at'] as String).toLocal(),
  );

  final int stationId;
  final DateTime expiresAt;

  Map<String, dynamic> toMap() => {
    'station': stationId,
    'expires_at': expiresAt.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is RideSession &&
      other.stationId == stationId &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode => Object.hash(stationId, expiresAt);
}
