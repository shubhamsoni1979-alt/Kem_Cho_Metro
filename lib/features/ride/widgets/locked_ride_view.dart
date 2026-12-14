import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/form_error_text.dart';
import '../data/ride_failure.dart';
import '../providers/ride_providers.dart';

/// The ride room before the server confirms I'm at a station.
class LockedRideView extends ConsumerWidget {
  const LockedRideView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = ref.watch(startRideProvider);
    final error = start.hasError ? start.error : null;
    final fix = error is RideFailure ? error.fix : SettingsFix.none;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.lock_rounded,
                size: AppSpacing.heroIcon,
                color: colors.orange,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'The ride room opens when you are on the metro',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              "We check once that you're at a station. Your location is "
              'never saved.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: colors.muted),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (error != null) FormErrorText(AppFailure.messageOf(error)),
            AppButton(
              label: "I'm on the metro",
              icon: Icons.train_rounded,
              isLoading: start.isLoading,
              onPressed: () => ref.read(startRideProvider.notifier).start(),
            ),
            if (fix != SettingsFix.none) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Open settings',
                icon: Icons.settings_rounded,
                variant: AppButtonVariant.outlined,
                onPressed: () =>
                    ref.read(locationSourceProvider).openSettings(fix),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
