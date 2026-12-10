import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Material 3 theme built only from the brand tokens.
abstract final class AppTheme {
  // Type scale from the brief: titles 20-28 (w800), body 14-16, caption 12.
  static const double _titleXl = 28;
  static const double _titleLg = 24;
  static const double _titleMd = 20;
  static const double _bodyLg = 16;
  static const double _bodyMd = 14;
  static const double _caption = 12;

  static const FontWeight _heavy = FontWeight.w800;
  static const FontWeight _bold = FontWeight.w700;

  static final ThemeData light = _build();

  static ThemeData _build() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.ink,
          secondary: AppColors.sky,
          onSecondary: AppColors.ink,
          tertiary: AppColors.mint,
          onTertiary: AppColors.ink,
          error: AppColors.error,
          onError: AppColors.white,
          surface: AppColors.background,
          onSurface: AppColors.ink,
        );

    const textTheme = TextTheme(
      headlineMedium: TextStyle(fontSize: _titleXl, fontWeight: _heavy),
      headlineSmall: TextStyle(fontSize: _titleLg, fontWeight: _heavy),
      titleLarge: TextStyle(fontSize: _titleMd, fontWeight: _heavy),
      titleMedium: TextStyle(fontSize: _bodyLg, fontWeight: _bold),
      bodyLarge: TextStyle(fontSize: _bodyLg),
      bodyMedium: TextStyle(fontSize: _bodyMd),
      bodySmall: TextStyle(fontSize: _caption),
      labelLarge: TextStyle(fontSize: _bodyLg, fontWeight: _bold),
      labelSmall: TextStyle(fontSize: _caption),
    );

    final themedText = textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
    );
    const buttonMinSize = Size(
      AppSpacing.minTouchTarget,
      AppSpacing.buttonHeight,
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl);

    OutlineInputBorder inputBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: themedText,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: themedText.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.ink,
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: themedText.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          side: const BorderSide(color: AppColors.ink),
          textStyle: themedText.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: buttonMinSize,
          shape: buttonShape,
          textStyle: themedText.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: inputBorder(AppColors.ink),
        enabledBorder: inputBorder(AppColors.ink),
        focusedBorder: inputBorder(AppColors.primary, width: 2),
        errorBorder: inputBorder(AppColors.error),
        focusedErrorBorder: inputBorder(AppColors.error, width: 2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: themedText.bodyMedium?.copyWith(
          color: AppColors.white,
        ),
        actionTextColor: AppColors.sun,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
    );
  }
}
