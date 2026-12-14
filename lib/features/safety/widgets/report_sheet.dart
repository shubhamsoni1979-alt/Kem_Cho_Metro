import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/form_error_text.dart';
import '../data/report_reason.dart';
import '../providers/safety_providers.dart';

/// Asks why, then reports [targetName] (about [messageId] if given).
Future<void> showReportSheet(
  BuildContext context, {
  required String targetUserId,
  required String targetName,
  String? messageId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _ReportSheet(
      targetUserId: targetUserId,
      targetName: targetName,
      messageId: messageId,
      screen: context,
    ),
  );
}

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({
    required this.targetUserId,
    required this.targetName,
    required this.messageId,
    required this.screen,
  });

  final String targetUserId;
  final String targetName;
  final String? messageId;

  /// For the thank-you snack after the sheet closes.
  final BuildContext screen;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  ReportReason? _reason;

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null) return;
    final ok = await ref
        .read(reportProvider.notifier)
        .report(
          targetUserId: widget.targetUserId,
          messageId: widget.messageId,
          reason: reason,
        );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    if (widget.screen.mounted) {
      showAppSnack(widget.screen, "Thanks for reporting. We'll review it.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportProvider);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        0,
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Report ${widget.targetName}', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            "They won't know you reported them.",
            style: textTheme.bodyMedium?.copyWith(color: colors.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final reason in ReportReason.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: _reason == reason,
              selectedColor: colors.text,
              title: Text(reason.label),
              trailing: Icon(
                _reason == reason
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: _reason == reason ? colors.orange : colors.muted,
              ),
              onTap: () => setState(() => _reason = reason),
            ),
          const SizedBox(height: AppSpacing.md),
          if (state.hasError) FormErrorText(AppFailure.messageOf(state.error)),
          AppButton(
            label: 'Report',
            icon: Icons.flag_rounded,
            isLoading: state.isLoading,
            onPressed: _reason == null ? null : _submit,
          ),
        ],
      ),
    );
  }
}

/// Asks to confirm, then blocks [name]. Returns true if blocked.
Future<bool> confirmAndBlock(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required String name,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text('Block $name?'),
      content: const Text(
        "You won't see each other's messages or check-ins, and any friend "
        'request between you is removed.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return false;
  try {
    await ref.read(blockedUsersProvider.notifier).block(userId);
  } on Object catch (error) {
    if (context.mounted) {
      showAppSnack(context, AppFailure.messageOf(error), isError: true);
    }
    return false;
  }
  if (context.mounted) showAppSnack(context, '$name is blocked.');
  return true;
}

/// A sheet with "Report [name]" and "Block [name]". [messageId] is the
/// ride room message being reported, if any.
Future<void> showRiderActions(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required String name,
  String? messageId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.flag_rounded),
          title: Text('Report $name'),
          onTap: () {
            Navigator.of(sheet).pop();
            showReportSheet(
              context,
              targetUserId: userId,
              targetName: name,
              messageId: messageId,
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.block_rounded),
          title: Text('Block $name'),
          onTap: () {
            Navigator.of(sheet).pop();
            confirmAndBlock(context, ref, userId: userId, name: name);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    ),
  );
}
