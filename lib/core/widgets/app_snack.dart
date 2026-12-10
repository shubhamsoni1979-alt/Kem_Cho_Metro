import 'package:material_ui/material_ui.dart';

/// Shows a short message at the bottom, replacing any snack already showing.
/// Errors use the error colour (white text on red meets AA).
void showAppSnack(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? colorScheme.error : null,
      ),
    );
}
