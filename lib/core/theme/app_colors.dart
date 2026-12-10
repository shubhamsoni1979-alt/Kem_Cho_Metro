import 'package:material_ui/material_ui.dart';

/// Brand colours. Orange, sun, mint and sky carry ink text (white text on
/// orange fails WCAG AA); ink and error carry white text.
abstract final class AppColors {
  static const Color primary = Color(0xFFF26A1B);
  static const Color ink = Color(0xFF1D1B4C);
  static const Color background = Color(0xFFFFFAF3);
  static const Color sun = Color(0xFFFFD23F);
  static const Color mint = Color(0xFF3DDC97);
  static const Color sky = Color(0xFF4DB8FF);
  static const Color error = Color(0xFFD93025);
  static const Color white = Color(0xFFFFFFFF);

  /// Soft card shadow: ink at about 8% opacity.
  static const Color shadow = Color(0x141D1B4C);

  // Avatar artwork palette.
  static const List<Color> avatarBackgrounds = [sun, mint, sky, primary];
  static const List<Color> avatarSkinTones = [
    Color(0xFFFFDBB4),
    Color(0xFFEDB98A),
    Color(0xFFC68642),
    Color(0xFF8D5524),
  ];
  static const List<Color> avatarHair = [
    Color(0xFF2B1B17),
    Color(0xFF6B3E26),
    Color(0xFFE3B04B),
    ink,
  ];
}
