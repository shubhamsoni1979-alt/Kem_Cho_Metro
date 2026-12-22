import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/link_opener.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../providers/consent_provider.dart';

/// First launch: what the app collects, in plain words, before sign-up.
class ConsentScreen extends ConsumerWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        'Kem cho! Your data, in short',
                        style: textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'This is what Kem Cho Metro uses to work:',
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const AppCard(
                      child: Column(
                        spacing: AppSpacing.lg,
                        children: [
                          _Item(
                            icon: Icons.mail_rounded,
                            title: 'Email',
                            text: 'To log you in. Other riders never see it.',
                          ),
                          _Item(
                            icon: Icons.face_rounded,
                            title: 'Nickname and avatar',
                            text: 'How other riders see you.',
                          ),
                          _Item(
                            icon: Icons.train_rounded,
                            title: 'Station check-ins and rides',
                            text:
                                "For Who's here, your streak and your "
                                'station stamps.',
                          ),
                          _Item(
                            icon: Icons.forum_rounded,
                            title: 'Chat',
                            text:
                                'Your messages in the ride room and with '
                                'friends.',
                          ),
                          _Item(
                            icon: Icons.location_on_rounded,
                            title: 'Location',
                            text:
                                'Only when you tap "I\'m on the metro", to '
                                "check you're at a station. We never store "
                                'your coordinates, only the station.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'You can delete your account and all of this any time '
                      'in Settings.',
                      style: textTheme.bodyMedium,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () async {
                          final opened = await openLink(Links.privacy);
                          if (!opened && context.mounted) {
                            showAppSnack(
                              context,
                              "Couldn't open the link.",
                              isError: true,
                            );
                          }
                        },
                        child: const Text('Read the Privacy Policy'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: AppButton(
                label: 'I agree, continue',
                onPressed: ref.read(consentProvider.notifier).accept,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.orange),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                Text(
                  text,
                  style: textTheme.bodyMedium?.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
