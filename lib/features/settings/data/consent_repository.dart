import 'package:shared_preferences/shared_preferences.dart';

/// Remembers on this phone that the data notice was accepted.
class ConsentRepository {
  const ConsentRepository(this._prefs);

  final SharedPreferences _prefs;

  /// Raise this when what we collect changes, to show the notice again.
  static const int version = 1;
  static const String key = 'data_notice_version';

  bool load() => (_prefs.getInt(key) ?? 0) >= version;

  Future<void> accept() => _prefs.setInt(key, version);
}
