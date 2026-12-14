import '../../../core/utils/app_failure.dart';

/// Which settings screen can fix a [RideFailure].
enum SettingsFix { none, app, location }

/// A friendly ride error, sometimes with a settings screen that fixes it.
class RideFailure extends AppFailure {
  const RideFailure(super.message, {this.fix = SettingsFix.none});

  final SettingsFix fix;

  static const RideFailure tooFar = RideFailure(
    'Go to a metro station first. The ride room opens at the station.',
  );
  static const RideFailure mocked = RideFailure(
    'Turn off fake location apps and try again.',
  );
  static const RideFailure lowAccuracy = RideFailure(
    "We couldn't pin your location exactly. Move to an open spot and "
    'try again.',
  );
  static const RideFailure rateLimited = RideFailure(
    'Too many tries. Please wait a while and try again.',
  );
  static const RideFailure notReady = RideFailure(
    "The ride room isn't ready yet. Please try again later.",
  );
  static const RideFailure noFix = RideFailure(
    "Couldn't get your location. Try again.",
  );
  static const RideFailure locationOff = RideFailure(
    'Turn on location to start a ride.',
    fix: SettingsFix.location,
  );
  static const RideFailure permissionDenied = RideFailure(
    'Allow location to start a ride. We check it once and never save it.',
  );
  static const RideFailure permissionBlocked = RideFailure(
    'Location is blocked for Kem Cho Metro. Allow it in Settings.',
    fix: SettingsFix.app,
  );
  static const RideFailure banned = RideFailure(
    'Your account is suspended, so you can’t start a ride.',
  );
  static const RideFailure signedOut = RideFailure(
    'Your session ended. Please log in again.',
  );
}
