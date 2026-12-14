import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'ride_failure.dart';

/// One location reading. Sent once to the server and never stored.
@immutable
class LocationReading {
  const LocationReading({
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.mocked,
  });

  final double lat;
  final double lng;

  /// Metres.
  final double accuracy;
  final bool mocked;

  Map<String, dynamic> toMap() => {
    'lat': lat,
    'lng': lng,
    'accuracy': accuracy,
    'mocked': mocked,
  };
}

/// Asks for permission and reads the phone's location.
abstract interface class LocationSource {
  /// Throws a [RideFailure] when location is off, denied or unavailable.
  Future<LocationReading> current();

  Future<void> openSettings(SettingsFix fix);
}

class GeolocatorLocationSource implements LocationSource {
  const GeolocatorLocationSource();

  static const Duration _timeLimit = Duration(seconds: 20);

  @override
  Future<LocationReading> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw RideFailure.locationOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
        throw RideFailure.permissionDenied;
      case LocationPermission.deniedForever:
        throw RideFailure.permissionBlocked;
      case LocationPermission.whileInUse:
      case LocationPermission.always:
      case LocationPermission.unableToDetermine:
        break;
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _timeLimit,
        ),
      );
      return LocationReading(
        lat: position.latitude,
        lng: position.longitude,
        accuracy: position.accuracy,
        mocked: position.isMocked,
      );
    } on LocationServiceDisabledException {
      throw RideFailure.locationOff;
    } on PermissionDeniedException {
      throw RideFailure.permissionDenied;
    } on TimeoutException {
      throw RideFailure.noFix;
    } on Object {
      throw RideFailure.noFix;
    }
  }

  @override
  Future<void> openSettings(SettingsFix fix) async {
    switch (fix) {
      case SettingsFix.app:
        await Geolocator.openAppSettings();
      case SettingsFix.location:
        await Geolocator.openLocationSettings();
      case SettingsFix.none:
        break;
    }
  }
}
