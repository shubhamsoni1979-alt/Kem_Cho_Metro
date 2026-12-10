import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_error_text.dart';
import '../data/auth_repository.dart';
import '../providers/sign_up_providers.dart';
import '../widgets/avatar_seed_picker.dart';
import '../widgets/terms_checkbox.dart';

/// Create an account: email, password, nickname, avatar and the 18+ terms.
/// The database creates the profile from this data.
class SignUpScreen extends ConsumerWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final form = ref.read(signUpFormProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WatchedField(
                  label: 'Email',
                  error: (f) => f.emailError,
                  maxLength: Validators.emailMaxLength,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  onChanged: form.setEmail,
                ),
                const SizedBox(height: AppSpacing.md),
                _WatchedField(
                  label: 'Password',
                  hint: 'At least ${Validators.passwordMinLength} characters',
                  error: (f) => f.passwordError,
                  obscure: true,
                  maxLength: Validators.passwordMaxLength,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: form.setPassword,
                ),
                const SizedBox(height: AppSpacing.md),
                const _NicknameField(),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Pick your avatar',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                const _SeedPicker(),
                const SizedBox(height: AppSpacing.lg),
                const _Terms(),
                const SizedBox(height: AppSpacing.lg),
                const _SubmitButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A text field that rebuilds only when its own error changes.
class _WatchedField extends ConsumerWidget {
  const _WatchedField({
    required this.label,
    required this.error,
    required this.onChanged,
    required this.maxLength,
    this.hint,
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
  });

  final String label;
  final String? Function(SignUpForm) error;
  final ValueChanged<String> onChanged;
  final int maxLength;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppTextField(
      label: label,
      hintText: hint,
      errorText: ref.watch(signUpFormProvider.select(error)),
      obscure: obscure,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      autofillHints: autofillHints,
      onChanged: onChanged,
    );
  }
}

class _NicknameField extends ConsumerWidget {
  const _NicknameField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = ref.watch(signUpFormProvider.select((f) => f.nicknameError));
    final status = ref.watch(
      signUpFormProvider.select((f) => f.nicknameStatus),
    );
    return AppTextField(
      label: 'Nickname',
      hintText: '3-16 letters, numbers or _',
      errorText: error,
      helperText: switch (status) {
        NicknameStatus.checking => 'Checking...',
        NicknameStatus.available => 'Nice, that nickname is free!',
        _ => null,
      },
      maxLength: Validators.nicknameMaxLength,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.newUsername],
      onChanged: ref.read(signUpFormProvider.notifier).setNickname,
    );
  }
}

class _SeedPicker extends ConsumerWidget {
  const _SeedPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AvatarSeedPicker(
      count: SignUpForm.seedCount,
      selected: ref.watch(signUpFormProvider.select((f) => f.avatarSeed)),
      onSelected: ref.read(signUpFormProvider.notifier).setAvatarSeed,
    );
  }
}

class _Terms extends ConsumerWidget {
  const _Terms();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TermsCheckbox(
      value: ref.watch(signUpFormProvider.select((f) => f.accepted)),
      onChanged: ref.read(signUpFormProvider.notifier).setAccepted,
    );
  }
}

class _SubmitButton extends ConsumerWidget {
  const _SubmitButton();

  Future<void> _submit(BuildContext context, WidgetRef ref) async {
    final outcome = await ref
        .read(signUpControllerProvider.notifier)
        .signUp(ref.read(signUpFormProvider));
    // signedIn: the auth gate in app.dart closes this screen by itself.
    if (outcome == SignUpOutcome.confirmEmail && context.mounted) {
      showAppSnack(
        context,
        'Account created! Check your email to confirm it, then log in.',
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canSubmit = ref.watch(signUpFormProvider.select((f) => f.canSubmit));
    final isLoading = ref.watch(
      signUpControllerProvider.select((s) => s.isLoading),
    );
    final error = ref.watch(signUpControllerProvider.select((s) => s.error));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) FormErrorText(AppFailure.messageOf(error)),
        AppButton(
          label: 'Create account',
          isLoading: isLoading,
          onPressed: canSubmit ? () => _submit(context, ref) : null,
        ),
      ],
    );
  }
}
