import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Material 3 light and dark themes built from the same [AppColors] tokens.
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

  static final ThemeData light = _build(AppColors.light, Brightness.light);
  static final ThemeData dark = _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: c.orange,
          brightness: brightness,
        ).copyWith(
          primary: c.orange,
          onPrimary: c.onOrange,
          secondary: c.sky,
          onSecondary: c.onOrange,
          tertiary: c.mint,
          onTertiary: c.onOrange,
          error: c.error,
          onError: c.onError,
          surface: c.background,
          onSurface: c.text,
          onSurfaceVariant: c.muted,
          surfaceContainerHighest: c.card,
          outline: c.text,
          outlineVariant: c.line,
          inverseSurface: c.text,
          onInverseSurface: c.background,
          shadow: c.shadow,
        );

    final textTheme = const TextTheme(
      headlineMedium: TextStyle(fontSize: _titleXl, fontWeight: _heavy),
      headlineSmall: TextStyle(fontSize: _titleLg, fontWeight: _heavy),
      titleLarge: TextStyle(fontSize: _titleMd, fontWeight: _heavy),
      titleMedium: TextStyle(fontSize: _bodyLg, fontWeight: _bold),
      bodyLarge: TextStyle(fontSize: _bodyLg),
      bodyMedium: TextStyle(fontSize: _bodyMd),
      bodySmall: TextStyle(fontSize: _caption),
      labelLarge: TextStyle(fontSize: _bodyLg, fontWeight: _bold),
      labelSmall: TextStyle(fontSize: _caption),
    ).apply(bodyColor: c.text, displayColor: c.text);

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
      brightness: brightness,
      colorScheme: colorScheme,
      extensions: [c],
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.line,
      textTheme: textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      iconTheme: IconThemeData(color: c.text),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.orange,
          foregroundColor: c.onOrange,
          disabledBackgroundColor: c.line,
          disabledForegroundColor: c.muted,
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.text,
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          side: BorderSide(color: c.text),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.text,
          minimumSize: buttonMinSize,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        labelStyle: TextStyle(color: c.muted),
        hintStyle: TextStyle(color: c.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: inputBorder(c.line),
        enabledBorder: inputBorder(c.line),
        focusedBorder: inputBorder(c.orange, width: 2),
        errorBorder: inputBorder(c.error),
        focusedErrorBorder: inputBorder(c.error, width: 2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: c.background),
        actionTextColor: c.orange,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: c.muted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusMd),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.orange),
    );
  }
}
