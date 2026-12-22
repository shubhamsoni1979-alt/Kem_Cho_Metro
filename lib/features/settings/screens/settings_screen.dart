import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/utils/link_opener.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../providers/account_providers.dart';
import '../widgets/delete_account_dialog.dart';

/// Privacy switches, help links and account deletion.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Heading('Privacy'),
              const AppCard(child: _PrivacySwitches()),
              const SizedBox(height: AppSpacing.xl),
              const _Heading('Help and legal'),
              AppCard(
                child: Column(
                  children: [
                    _LinkTile(
                      icon: Icons.description_rounded,
                      label: 'Terms',
                      uri: Links.terms,
                    ),
                    _LinkTile(
                      icon: Icons.privacy_tip_rounded,
                      label: 'Privacy Policy',
                      uri: Links.privacy,
                    ),
                    _LinkTile(
                      icon: Icons.groups_rounded,
                      label: 'Community rules',
                      uri: Links.rules,
                    ),
                    _LinkTile(
                      icon: Icons.mail_rounded,
                      label: 'Contact us',
                      subtitle: Links.contactEmail,
                      uri: Links.contact,
                    ),
                    _LinkTile(
                      icon: Icons.bug_report_rounded,
                      label: 'Report a bug',
                      uri: Links.reportBug,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const _Heading('Account'),
              const AppCard(child: _DeleteTile()),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class _PrivacySwitches extends ConsumerWidget {
  const _PrivacySwitches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(accountPrivacyProvider.notifier);

    Future<void> save(Future<Object?> saving) async {
      final error = await saving;
      if (error != null && context.mounted) {
        showAppSnack(context, AppFailure.messageOf(error), isError: true);
      }
    }

    return ref
        .watch(accountPrivacyProvider)
        .when(
          loading: () => const LoadingView(message: 'Loading your choices...'),
          error: (error, _) => ErrorView(
            title: "Couldn't load your privacy choices",
            message: AppFailure.messageOf(error),
            onRetry: () => ref.invalidate(accountPrivacyProvider),
          ),
          data: (privacy) => Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: privacy.rideQuietly,
                onChanged: (v) => save(notifier.setRideQuietly(v)),
                title: const Text('Ride quietly'),
                subtitle: const Text(
                  "Hide me from Who's here and from random games.",
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: privacy.receiveRequests,
                onChanged: (v) => save(notifier.setReceiveRequests(v)),
                title: const Text('Receive friend requests'),
                subtitle: Text(
                  privacy.receiveRequests
                      ? 'Everyone can send you a request.'
                      : 'Nobody can send you a request.',
                ),
              ),
            ],
          ),
        );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.label,
    required this.uri,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final Uri uri;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.open_in_new_rounded),
      onTap: () async {
        final opened = await openLink(uri);
        if (!opened && context.mounted) {
          showAppSnack(
            context,
            uri.scheme == 'mailto'
                ? "Couldn't open your mail app. "
                      'Write to ${Links.contactEmail}.'
                : "Couldn't open the link.",
            isError: true,
          );
        }
      },
    );
  }
}

class _DeleteTile extends StatelessWidget {
  const _DeleteTile();

  @override
  Widget build(BuildContext context) {
    final color = context.colors.error;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.delete_forever_rounded, color: color),
      title: Text('Delete account', style: TextStyle(color: color)),
      subtitle: const Text('Removes your profile and all your data for good.'),
      onTap: () => showDeleteAccountDialog(context),
    );
  }
}
