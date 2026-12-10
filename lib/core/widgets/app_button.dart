import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

enum AppButtonVariant { filled, outlined }

/// Pill button, 48 high. While [isLoading] it shows a spinner and ignores
/// taps, which prevents double submits.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.isLoading = false,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filled = variant == AppButtonVariant.filled;
    final tap = isLoading ? null : onPressed;
    final leading = icon;

    final Widget content = isLoading
        ? SizedBox.square(
            dimension: AppSpacing.progressSize,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.progressStroke,
              color: filled ? colorScheme.onPrimary : colorScheme.onSurface,
            ),
          )
        : Text(label, textAlign: TextAlign.center);

    // While loading the button is disabled but keeps its normal colours,
    // so it does not look broken.
    final ButtonStyle? style = !isLoading
        ? null
        : filled
        ? FilledButton.styleFrom(
            disabledBackgroundColor: colorScheme.primary,
            disabledForegroundColor: colorScheme.onPrimary,
          )
        : OutlinedButton.styleFrom(
            disabledForegroundColor: colorScheme.onSurface,
            side: BorderSide(color: colorScheme.onSurface),
          );

    final Widget button;
    if (leading != null && !isLoading) {
      button = filled
          ? FilledButton.icon(
              onPressed: tap,
              icon: Icon(leading),
              label: content,
            )
          : OutlinedButton.icon(
              onPressed: tap,
              icon: Icon(leading),
              label: content,
            );
    } else {
      button = filled
          ? FilledButton(onPressed: tap, style: style, child: content)
          : OutlinedButton(onPressed: tap, style: style, child: content);
    }

    return Semantics(
      button: true,
      enabled: tap != null,
      label: isLoading ? '$label, loading' : null,
      excludeSemantics: isLoading,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}
