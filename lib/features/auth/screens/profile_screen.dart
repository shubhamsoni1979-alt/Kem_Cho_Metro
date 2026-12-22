import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/avatar_ring.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/form_error_text.dart';
import '../../../core/widgets/loading_view.dart';
import '../../settings/screens/settings_screen.dart';
import '../data/profile.dart';
import '../providers/auth_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/avatar_editor_sheet.dart';
import '../widgets/nickname_editor.dart';

/// Change nickname and avatar, open Settings, and log out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: profile.when(
          data: (p) => _ProfileBody(profile: p),
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: AppFailure.messageOf(error),
            onRetry: () => ref.invalidate(myProfileProvider),
          ),
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.profile});

  final Profile profile;

  Future<void> _editAvatar(BuildContext context) async {
    final saved = await showAvatarEditor(context, initial: profile.avatar);
    if (saved != null && context.mounted) {
      showAppSnack(context, 'Avatar saved');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: AvatarRing(
              child: AppAvatar(
                config: profile.avatar,
                size: AppAvatarSize.large,
                semanticLabel: 'Your avatar',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: AppButton(
              label: 'Edit avatar',
              icon: Icons.edit_rounded,
              variant: AppButtonVariant.outlined,
              expand: false,
              onPressed: () => _editAvatar(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // Keyed by name so the field resets after a successful save.
          NicknameEditor(key: ValueKey(profile.name), initial: profile.name),
          const SizedBox(height: AppSpacing.xxl),
          const _LogoutButton(),
        ],
      ),
    );
  }
}

class _LogoutButton extends ConsumerWidget {
  const _LogoutButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      logoutControllerProvider.select((s) => s.isLoading),
    );
    final error = ref.watch(logoutControllerProvider.select((s) => s.error));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) FormErrorText(AppFailure.messageOf(error)),
        AppButton(
          label: 'Log out',
          icon: Icons.logout_rounded,
          variant: AppButtonVariant.outlined,
          isLoading: isLoading,
          onPressed: () => ref.read(logoutControllerProvider.notifier).logOut(),
        ),
      ],
    );
  }
}
