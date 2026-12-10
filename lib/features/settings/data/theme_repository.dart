import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves the light/dark choice on the device.
class ThemeRepository {
  const ThemeRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _key = 'theme_mode';

  /// Follows the system until the user picks a mode.
  ThemeMode load() {
    final saved = _prefs.getString(_key);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> save(ThemeMode mode) => _prefs.setString(_key, mode.name);
}
