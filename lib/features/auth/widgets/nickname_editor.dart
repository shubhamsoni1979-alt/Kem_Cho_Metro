import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_error_text.dart';
import '../providers/profile_providers.dart';

/// Nickname field with its own Save button. Save is enabled only when the
/// new name is valid and different from the current one.
class NicknameEditor extends ConsumerStatefulWidget {
  const NicknameEditor({super.key, required this.initial});

  final String initial;

  @override
  ConsumerState<NicknameEditor> createState() => _NicknameEditorState();
}

class _NicknameEditorState extends ConsumerState<NicknameEditor> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await ref
        .read(nicknameSaveProvider.notifier)
        .save(_controller.text);
    if (saved && mounted) showAppSnack(context, 'Nickname saved');
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(nicknameSaveProvider.select((s) => s.isLoading));
    final error = ref.watch(nicknameSaveProvider.select((s) => s.error));
    // Rebuilds only this small widget as the user types.
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (_, value, _) {
        final text = value.text.trim();
        final formatError = text.isEmpty ? null : Validators.nickname(text);
        final canSave =
            formatError == null && text.isNotEmpty && text != widget.initial;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Nickname',
              controller: _controller,
              errorText: formatError,
              maxLength: Validators.nicknameMaxLength,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => canSave ? _save() : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (error != null) FormErrorText(AppFailure.messageOf(error)),
            AppButton(
              label: 'Save nickname',
              isLoading: isSaving,
              onPressed: canSave ? _save : null,
            ),
          ],
        );
      },
    );
  }
}
