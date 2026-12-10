import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_error_text.dart';
import '../../settings/widgets/theme_toggle_button.dart';
import '../providers/auth_providers.dart';
import 'sign_up_screen.dart';

/// Email and password log in. Success needs no navigation: the auth gate
/// in app.dart swaps to Home.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final form = ref.read(loginFormProvider.notifier);
    return Scaffold(
      appBar: AppBar(actions: const [ThemeToggleButton()]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Kem Cho Metro', style: textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.xs),
                Text('Log in to ride together.', style: textTheme.bodyLarge),
                const SizedBox(height: AppSpacing.xl),
                const _EmailField(),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Password',
                  obscure: true,
                  maxLength: Validators.passwordMaxLength,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onChanged: form.setPassword,
                ),
                const SizedBox(height: AppSpacing.xl),
                const _LoginButton(),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SignUpScreen(),
                    ),
                  ),
                  child: const Text('Create account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmailField extends ConsumerWidget {
  const _EmailField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = ref.watch(loginFormProvider.select((f) => f.emailError));
    return AppTextField(
      label: 'Email',
      errorText: error,
      maxLength: Validators.emailMaxLength,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      onChanged: ref.read(loginFormProvider.notifier).setEmail,
    );
  }
}

class _LoginButton extends ConsumerWidget {
  const _LoginButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canSubmit = ref.watch(loginFormProvider.select((f) => f.canSubmit));
    final isLoading = ref.watch(
      loginControllerProvider.select((s) => s.isLoading),
    );
    final error = ref.watch(loginControllerProvider.select((s) => s.error));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) FormErrorText(AppFailure.messageOf(error)),
        AppButton(
          label: 'Log in',
          isLoading: isLoading,
          onPressed: canSubmit
              ? () => ref
                    .read(loginControllerProvider.notifier)
                    .logIn(ref.read(loginFormProvider))
              : null,
        ),
      ],
    );
  }
}
