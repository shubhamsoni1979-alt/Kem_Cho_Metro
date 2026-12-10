import 'package:material_ui/material_ui.dart';

/// One avatar look. Rendered as a bust (AppAvatar) or a full body
/// (AppAvatarBody). Stored in `profiles.avatar` as jsonb.
@immutable
class AvatarConfig {
  const AvatarConfig({
    this.skin = 0,
    this.hairStyle = 0,
    this.hairColor = 0,
    this.outfit = 0,
    this.mood = 0,
    this.background = 0,
  });

  /// Turns a legacy `avatar_seed` into a config, so seeds keep working.
  /// The same seed always gives the same look on phones and web.
  factory AvatarConfig.fromSeed(int seed) {
    var state = (seed & _mask32) ^ 0x9E3779B9;
    int next(int range) {
      // xorshift32, masked to 32 bits so every platform agrees.
      state ^= (state << 13) & _mask32;
      state ^= state >> 17;
      state ^= (state << 5) & _mask32;
      state &= _mask32;
      return state % range;
    }

    return AvatarConfig(
      skin: next(skinCount),
      hairStyle: next(hairStyleCount),
      hairColor: next(hairColorCount),
      outfit: next(outfitCount),
      mood: next(moodCount),
      background: next(backgroundCount),
    );
  }

  /// Reads a stored config. Missing or out-of-range values fall back to 0,
  /// so bad data can never crash the painter.
  factory AvatarConfig.fromMap(Map<String, dynamic> map) {
    int read(String key, int count) {
      final value = map[key];
      return value is int && value >= 0 && value < count ? value : 0;
    }

    return AvatarConfig(
      skin: read(_skinKey, skinCount),
      hairStyle: read(_hairStyleKey, hairStyleCount),
      hairColor: read(_hairColorKey, hairColorCount),
      outfit: read(_outfitKey, outfitCount),
      mood: read(_moodKey, moodCount),
      background: read(_backgroundKey, backgroundCount),
    );
  }

  /// Picks the profile's `avatar` jsonb, falling back to `avatar_seed`.
  factory AvatarConfig.fromProfile(Map<String, dynamic> profile) {
    final avatar = profile['avatar'];
    if (avatar is Map<String, dynamic>) return AvatarConfig.fromMap(avatar);
    final seed = profile['avatar_seed'];
    return seed is int ? AvatarConfig.fromSeed(seed) : const AvatarConfig();
  }

  static const int _mask32 = 0xFFFFFFFF;

  static const int skinCount = 4;
  static const int hairStyleCount = 3;
  static const int hairColorCount = 4;
  static const int outfitCount = 5;
  static const int moodCount = 3;
  static const int backgroundCount = 5;

  static const String _skinKey = 'skin';
  static const String _hairStyleKey = 'hair_style';
  static const String _hairColorKey = 'hair_color';
  static const String _outfitKey = 'outfit';
  static const String _moodKey = 'mood';
  static const String _backgroundKey = 'background';

  /// 0-3, light to deep.
  final int skin;

  /// 0 short, 1 long, 2 bun.
  final int hairStyle;

  /// 0-3.
  final int hairColor;

  /// 0-4.
  final int outfit;

  /// 0 happy, 1 chill, 2 excited.
  final int mood;

  /// 0-4.
  final int background;

  Map<String, dynamic> toMap() => {
    _skinKey: skin,
    _hairStyleKey: hairStyle,
    _hairColorKey: hairColor,
    _outfitKey: outfit,
    _moodKey: mood,
    _backgroundKey: background,
  };

  AvatarConfig copyWith({
    int? skin,
    int? hairStyle,
    int? hairColor,
    int? outfit,
    int? mood,
    int? background,
  }) {
    return AvatarConfig(
      skin: skin ?? this.skin,
      hairStyle: hairStyle ?? this.hairStyle,
      hairColor: hairColor ?? this.hairColor,
      outfit: outfit ?? this.outfit,
      mood: mood ?? this.mood,
      background: background ?? this.background,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AvatarConfig &&
      other.skin == skin &&
      other.hairStyle == hairStyle &&
      other.hairColor == hairColor &&
      other.outfit == outfit &&
      other.mood == mood &&
      other.background == background;

  @override
  int get hashCode =>
      Object.hash(skin, hairStyle, hairColor, outfit, mood, background);
}
