import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Primary pill button. While [isLoading] it shows a spinner and ignores
/// taps, which prevents double submits.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Widget child = isLoading
        ? SizedBox.square(
            dimension: AppSpacing.progressSize,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.progressStroke,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
          )
        : Text(label, textAlign: TextAlign.center);

    final button = icon == null || isLoading
        ? FilledButton(onPressed: isLoading ? null : onPressed, child: child)
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: child,
          );

    return Semantics(
      button: true,
      label: isLoading ? '$label, loading' : null,
      excludeSemantics: isLoading,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}
