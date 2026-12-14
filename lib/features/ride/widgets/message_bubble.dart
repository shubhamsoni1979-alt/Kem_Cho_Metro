import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../data/chat_message.dart';

/// One message. Mine sit on the right in sky blue; others on the left with
/// avatar and name on the first message of each run from the same sender.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.startsGroup,
    this.onRetry,
    this.onLongPress,
  });

  final ChatMessage message;
  final bool isMine;

  /// First (oldest) message of a run: shows avatar and name, adds space.
  final bool startsGroup;
  final VoidCallback? onRetry;
  final VoidCallback? onLongPress;

  /// Room left on the far side, so bubbles don't span the screen.
  static const double _sideInset = AppSpacing.xxl + AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final failed = message.status == SendStatus.failed;

    final bubble = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isMine ? colors.sky : colors.card,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: failed ? Border.all(color: colors.error) : null,
      ),
      child: Text(
        message.body,
        style: textTheme.bodyLarge?.copyWith(
          color: isMine ? colors.onOrange : colors.text,
        ),
      ),
    );

    final status = switch (message.status) {
      SendStatus.sent => null,
      SendStatus.sending => Text(
        'Sending…',
        style: textTheme.bodySmall?.copyWith(color: colors.muted),
      ),
      SendStatus.failed => Text(
        'Not sent. Tap to retry.',
        style: textTheme.bodySmall?.copyWith(color: colors.error),
      ),
    };

    final column = Column(
      crossAxisAlignment: isMine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (!isMine && startsGroup)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              message.senderName,
              style: textTheme.labelMedium?.copyWith(color: colors.muted),
            ),
          ),
        bubble,
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: status,
          ),
      ],
    );

    final row = Row(
      mainAxisAlignment: isMine
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isMine) ...[
          if (startsGroup)
            AppAvatar(config: message.avatar)
          else
            const SizedBox(width: AppSpacing.avatarMd),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: column),
      ],
    );

    final label = isMine
        ? 'You: ${message.body}'
        : '${message.senderName}: ${message.body}';
    return Padding(
      padding: EdgeInsets.only(
        top: startsGroup ? AppSpacing.md : AppSpacing.xs,
        left: isMine ? _sideInset : 0,
        right: isMine ? 0 : _sideInset,
      ),
      child: Semantics(
        label: switch (message.status) {
          SendStatus.sent => label,
          SendStatus.sending => '$label, sending',
          SendStatus.failed => '$label, not sent',
        },
        hint: failed ? 'Double tap to retry' : null,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: failed ? onRetry : null,
          onLongPress: onLongPress,
          child: row,
        ),
      ),
    );
  }
}
