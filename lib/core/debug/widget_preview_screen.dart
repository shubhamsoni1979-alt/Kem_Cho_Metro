import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/providers/theme_mode_provider.dart';
import '../../features/settings/widgets/theme_toggle_button.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_avatar.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_snack.dart';
import '../widgets/app_text_field.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

/// Debug-only app that shows every shared widget, to check spacing and sizes.
/// Started from main.dart with --dart-define=WIDGET_PREVIEW=true.
class WidgetPreviewApp extends ConsumerWidget {
  const WidgetPreviewApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Widget preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      home: const WidgetPreviewScreen(),
    );
  }
}

class WidgetPreviewScreen extends StatelessWidget {
  const WidgetPreviewScreen({super.key});

  static const List<Widget> _sections = [
    _Section(title: 'Buttons', child: _ButtonsDemo()),
    _Section(title: 'Avatars', child: _AvatarsDemo()),
    _Section(title: 'Text fields', child: _TextFieldsDemo()),
    _Section(title: 'Card', child: _CardDemo()),
    _Section(title: 'Snack', child: _SnackDemo()),
    _Section(
      title: 'Empty state',
      child: _DemoBox(
        child: EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'No riders yet',
          message: 'Check in at a station to meet people.',
        ),
      ),
    ),
    _Section(
      title: 'Loading',
      child: _DemoBox(child: LoadingView(message: 'Finding your train...')),
    ),
    _Section(
      title: 'Error',
      child: _DemoBox(child: ErrorView(onRetry: _noop)),
    ),
  ];

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Widget preview'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          itemCount: _sections.length,
          itemBuilder: (_, index) => _sections[index],
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xl),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    );
  }
}

/// Gives full-screen widgets (EmptyState, LoadingView, ErrorView) a fixed
/// height so they can sit inside the scrolling list.
class _DemoBox extends StatelessWidget {
  const _DemoBox({required this.child});

  static const double _height = AppSpacing.xxl * 10;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: AppCard(child: child),
    );
  }
}

class _ButtonsDemo extends StatelessWidget {
  const _ButtonsDemo();

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppButton(label: 'Check in', onPressed: _noop),
        AppButton(
          label: 'Add friend',
          icon: Icons.person_add_alt_1_rounded,
          onPressed: _noop,
        ),
        AppButton(
          label: 'Log out',
          variant: AppButtonVariant.outlined,
          onPressed: _noop,
        ),
        AppButton(label: 'Saving', isLoading: true, onPressed: _noop),
        AppButton(
          label: 'Saving',
          variant: AppButtonVariant.outlined,
          isLoading: true,
          onPressed: _noop,
        ),
        AppButton(label: 'Disabled', onPressed: null),
      ],
    );
  }
}

class _AvatarsDemo extends StatelessWidget {
  const _AvatarsDemo();

  static const int _seedCount = 12;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(
          spacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppAvatar(seed: 7, size: AppAvatarSize.small),
            AppAvatar(seed: 7),
            AppAvatar(seed: 7, size: AppAvatarSize.large),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (var seed = 0; seed < _seedCount; seed++)
              AppAvatar(
                seed: seed,
                size: AppAvatarSize.large,
                semanticLabel: 'Avatar $seed',
              ),
          ],
        ),
      ],
    );
  }
}

class _TextFieldsDemo extends StatelessWidget {
  const _TextFieldsDemo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppTextField(
          label: 'Nickname',
          hintText: '3-16 letters, numbers or _',
          maxLength: 16,
        ),
        AppTextField(label: 'Password', obscure: true),
        AppTextField(label: 'Email', errorText: 'Enter a valid email address.'),
      ],
    );
  }
}

class _CardDemo extends StatelessWidget {
  const _CardDemo();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          const AppAvatar(seed: 3, size: AppAvatarSize.large),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gujarat University', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text('Next train in 4 min', style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SnackDemo extends StatelessWidget {
  const _SnackDemo();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        AppButton(
          label: 'Show snack',
          expand: false,
          onPressed: () => showAppSnack(context, 'Checked in at Thaltej'),
        ),
        AppButton(
          label: 'Show error',
          variant: AppButtonVariant.outlined,
          expand: false,
          onPressed: () =>
              showAppSnack(context, 'No internet. Try again.', isError: true),
        ),
      ],
    );
  }
}
