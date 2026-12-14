import 'package:material_ui/material_ui.dart';

/// Colour tokens for one brightness, attached to ThemeData as an extension.
/// Widgets read them with `context.colors` and never hard-code colours.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.text,
    required this.card,
    required this.line,
    required this.muted,
    required this.orange,
    required this.orange2,
    required this.onOrange,
    required this.sky,
    required this.orangeText,
    required this.skyText,
    required this.mint,
    required this.sun,
    required this.error,
    required this.onError,
    required this.shadow,
    required this.mapBg,
    required this.road,
    required this.park,
    required this.water,
  });

  final Color background;
  final Color text;
  final Color card;
  final Color line;

  /// Secondary text; meets AA (4.5:1) on [background] and [card].
  final Color muted;

  /// Brand orange and the lighter start of the orange gradient.
  final Color orange;
  final Color orange2;

  /// Text and icons on orange (dark in both modes: light text on orange
  /// fails AA).
  final Color onOrange;
  final Color sky;

  /// Orange and sky blue dark enough for small text on [background]
  /// (AA 4.5:1). The plain [orange] and [sky] are for fills and bars.
  final Color orangeText;
  final Color skyText;
  final Color mint;
  final Color sun;
  final Color error;
  final Color onError;
  final Color shadow;

  // Map colours (used from M3b).
  final Color mapBg;
  final Color road;
  final Color park;
  final Color water;

  static const Color _orange = Color(0xFFF26A1B);
  static const Color _orange2 = Color(0xFFFF9A3C);
  static const Color _sky = Color(0xFF4DB8FF);
  static const Color _mint = Color(0xFF3DDC97);
  static const Color _sun = Color(0xFFFFD23F);
  static const Color _nearBlack = Color(0xFF16161D);

  static const AppColors light = AppColors(
    background: Color(0xFFFFFFFF),
    text: _nearBlack,
    card: Color(0xFFF5F6F8),
    line: Color(0xFFECEEF1),
    muted: Color(0xFF5F6068),
    orange: _orange,
    orange2: _orange2,
    onOrange: _nearBlack,
    sky: _sky,
    orangeText: Color(0xFFB54A0C),
    skyText: Color(0xFF0B6AA8),
    mint: _mint,
    sun: _sun,
    error: Color(0xFFD93025),
    onError: Color(0xFFFFFFFF),
    shadow: Color(0x1416161D),
    mapBg: Color(0xFFF2EFE9),
    road: Color(0xFFFFFFFF),
    park: Color(0xFFCDEFD8),
    water: Color(0xFFBFE3F7),
  );

  static const AppColors dark = AppColors(
    background: Color(0xFF111114),
    text: Color(0xFFF4F4F6),
    card: Color(0xFF1C1D22),
    line: Color(0xFF26272C),
    muted: Color(0xFFA3A4AD),
    orange: _orange,
    orange2: _orange2,
    onOrange: _nearBlack,
    sky: _sky,
    orangeText: _orange,
    skyText: _sky,
    mint: _mint,
    sun: _sun,
    // Lighter red: #D93025 is only 3.9:1 on the dark background.
    error: Color(0xFFFF6B5E),
    onError: _nearBlack,
    shadow: Color(0x66000000),
    mapBg: Color(0xFF17181C),
    road: Color(0xFF2A2B31),
    park: Color(0xFF1D3A2A),
    water: Color(0xFF1A3147),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? text,
    Color? card,
    Color? line,
    Color? muted,
    Color? orange,
    Color? orange2,
    Color? onOrange,
    Color? sky,
    Color? orangeText,
    Color? skyText,
    Color? mint,
    Color? sun,
    Color? error,
    Color? onError,
    Color? shadow,
    Color? mapBg,
    Color? road,
    Color? park,
    Color? water,
  }) {
    return AppColors(
      background: background ?? this.background,
      text: text ?? this.text,
      card: card ?? this.card,
      line: line ?? this.line,
      muted: muted ?? this.muted,
      orange: orange ?? this.orange,
      orange2: orange2 ?? this.orange2,
      onOrange: onOrange ?? this.onOrange,
      sky: sky ?? this.sky,
      orangeText: orangeText ?? this.orangeText,
      skyText: skyText ?? this.skyText,
      mint: mint ?? this.mint,
      sun: sun ?? this.sun,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      shadow: shadow ?? this.shadow,
      mapBg: mapBg ?? this.mapBg,
      road: road ?? this.road,
      park: park ?? this.park,
      water: water ?? this.water,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppColors(
      background: mix(background, other.background),
      text: mix(text, other.text),
      card: mix(card, other.card),
      line: mix(line, other.line),
      muted: mix(muted, other.muted),
      orange: mix(orange, other.orange),
      orange2: mix(orange2, other.orange2),
      onOrange: mix(onOrange, other.onOrange),
      sky: mix(sky, other.sky),
      orangeText: mix(orangeText, other.orangeText),
      skyText: mix(skyText, other.skyText),
      mint: mix(mint, other.mint),
      sun: mix(sun, other.sun),
      error: mix(error, other.error),
      onError: mix(onError, other.onError),
      shadow: mix(shadow, other.shadow),
      mapBg: mix(mapBg, other.mapBg),
      road: mix(road, other.road),
      park: mix(park, other.park),
      water: mix(water, other.water),
    );
  }
}

/// `context.colors.orange` reads the colour tokens for the current theme.
extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

/// Fixed artwork colours for avatars. They are illustration paint, not UI
/// colours, so avatars look the same in light and dark mode. List lengths
/// match the option counts in AvatarConfig.
abstract final class AvatarPalette {
  static const Color outline = Color(0xFF16161D);
  static const Color cheek = Color(0x66FF6F91);
  static const Color mouth = Color(0xFF7A1F2B);
  static const Color pants = Color(0xFF2F3E5C);
  static const Color shoes = Color(0xFF16161D);
  static const Color groundShadow = Color(0x2E000000);
  static const Color detailLight = Color(0xFFFFFFFF);
  static const Color detailDark = Color(0x33000000);

  static const List<Color> backgrounds = [
    Color(0xFFFFD23F),
    Color(0xFF3DDC97),
    Color(0xFF4DB8FF),
    Color(0xFFFF9A3C),
    Color(0xFFB79CFF),
  ];
  static const List<Color> skinTones = [
    Color(0xFFFFDBB4),
    Color(0xFFEDB98A),
    Color(0xFFC68642),
    Color(0xFF8D5524),
  ];
  static const List<Color> hair = [
    Color(0xFF2B1B17),
    Color(0xFF6B3E26),
    Color(0xFFE3B04B),
    Color(0xFF1D1B4C),
  ];
  static const List<Color> outfits = [
    Color(0xFFF26A1B),
    Color(0xFF2EC4B6),
    Color(0xFF7B61FF),
    Color(0xFFE63946),
    Color(0xFF1D3557),
  ];
}
