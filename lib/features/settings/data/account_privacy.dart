import 'package:flutter/foundation.dart';

/// Privacy choices stored in my profile and enforced by the database.
@immutable
class AccountPrivacy {
  const AccountPrivacy({this.rideQuietly = false, this.receiveRequests = true});

  /// Reads a `my_privacy()` row.
  factory AccountPrivacy.fromMap(Map<String, dynamic> map) => AccountPrivacy(
    rideQuietly: map['ride_quietly'] == true,
    receiveRequests: map['receive_requests'] != 'nobody',
  );

  /// Hides me from "Who's here" and from random games.
  final bool rideQuietly;

  /// Whether riders can send me friend requests (everyone or nobody).
  final bool receiveRequests;

  AccountPrivacy copyWith({bool? rideQuietly, bool? receiveRequests}) =>
      AccountPrivacy(
        rideQuietly: rideQuietly ?? this.rideQuietly,
        receiveRequests: receiveRequests ?? this.receiveRequests,
      );

  Map<String, dynamic> toMap() => {
    'ride_quietly': rideQuietly,
    'receive_requests': receiveRequests ? 'everyone' : 'nobody',
  };

  @override
  bool operator ==(Object other) =>
      other is AccountPrivacy &&
      other.rideQuietly == rideQuietly &&
      other.receiveRequests == receiveRequests;

  @override
  int get hashCode => Object.hash(rideQuietly, receiveRequests);
}
