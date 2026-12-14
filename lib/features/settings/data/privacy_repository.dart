import 'package:shared_preferences/shared_preferences.dart';

/// Saves privacy choices on the device.
class PrivacyRepository {
  const PrivacyRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _ghostKey = 'ghost_mode';

  /// Ghost mode is ON until the rider turns it off.
  bool loadGhostMode() => _prefs.getBool(_ghostKey) ?? true;

  Future<void> saveGhostMode(bool value) => _prefs.setBool(_ghostKey, value);
}
