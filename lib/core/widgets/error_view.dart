import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'app_button.dart';
import 'empty_state.dart';

/// Friendly error with an optional Retry button. Pass a human message, never
/// raw exception text.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    this.title = 'Something went wrong',
    this.message = 'Check your internet connection and try again.',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      iconColor: context.colors.error,
      title: title,
      message: message,
      action: retry == null
          ? null
          : AppButton(label: 'Retry', onPressed: retry, expand: false),
    );
  }
}
