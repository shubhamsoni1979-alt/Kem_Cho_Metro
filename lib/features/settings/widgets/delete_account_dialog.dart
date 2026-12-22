import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_error_text.dart';
import '../providers/account_providers.dart';

Future<void> showDeleteAccountDialog(BuildContext context) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => const DeleteAccountDialog(),
);

/// Asks the rider to type DELETE, then deletes the account.
class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref.read(deleteAccountProvider.notifier).delete();
    if (!ok) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Your account was deleted.')),
    );
    // Signing out already closes every screen; only close what is still open.
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(deleteAccountProvider);
    final busy = action.isLoading;
    final error = action.error;
    final colors = context.colors;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Delete your account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This permanently deletes your profile, messages, friends, '
              'games, streak and stamps. It cannot be undone.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Type ${DeleteAccountController.confirmWord} to confirm',
              controller: _controller,
              enabled: !busy,
              textInputAction: TextInputAction.done,
            ),
            if (error != null && !busy) ...[
              const SizedBox(height: AppSpacing.sm),
              FormErrorText(AppFailure.messageOf(error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (_, value, _) {
              final confirmed =
                  value.text.trim() == DeleteAccountController.confirmWord;
              return FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                ),
                onPressed: confirmed && !busy ? _delete : null,
                child: busy
                    ? SizedBox.square(
                        dimension: AppSpacing.progressSize,
                        child: CircularProgressIndicator(
                          strokeWidth: AppSpacing.progressStroke,
                          color: colors.error,
                          semanticsLabel: 'Deleting your account',
                        ),
                      )
                    : const Text('Delete account'),
              );
            },
          ),
        ],
      ),
    );
  }
}
