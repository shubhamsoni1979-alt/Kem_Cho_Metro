import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../data/chat_message.dart';
import 'voice_note_row.dart';

/// One message, Snapchat style: no bubbles. The first message of a run gets
/// an uppercase sender label (ME in orange, others in sky blue); every
/// message has a 3px bar in the sender's colour on its left.
class ChatMessageRow extends StatelessWidget {
  const ChatMessageRow({
    super.key,
    required this.message,
    required this.isMine,
    required this.startsGroup,
    this.onRetry,
    this.onLongPress,
  });

  final ChatMessage message;
  final bool isMine;

  /// First (oldest) message of a run from one sender.
  final bool startsGroup;
  final VoidCallback? onRetry;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final barColor = isMine ? colors.orange : colors.sky;
    final failed = message.status == SendStatus.failed;

    final Widget content = switch (message.kind) {
      MessageKind.text => Text(message.body, style: textTheme.bodyLarge),
      MessageKind.sticker => Align(
        alignment: Alignment.centerLeft,
        child: AppAvatar(config: message.avatar, size: AppAvatarSize.sticker),
      ),
      MessageKind.voice => VoiceNoteRow(
        meta: VoiceMeta.fromMap(message.meta),
        color: barColor,
      ),
    };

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

    final who = isMine ? 'You' : message.senderName;
    final what = switch (message.kind) {
      MessageKind.text => message.body,
      MessageKind.sticker => 'sent a sticker',
      MessageKind.voice => 'sent a voice note',
    };
    final label = switch (message.status) {
      SendStatus.sent => '$who: $what',
      SendStatus.sending => '$who: $what, sending',
      SendStatus.failed => '$who: $what, not sent',
    };

    return Padding(
      padding: EdgeInsets.only(
        top: startsGroup ? AppSpacing.md : AppSpacing.xs,
      ),
      child: Semantics(
        label: label,
        hint: failed ? 'Double tap to retry' : null,
        // Voice rows keep their own buttons for screen readers.
        excludeSemantics: message.kind != MessageKind.voice,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: failed ? onRetry : null,
          onLongPress: onLongPress,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (startsGroup)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    isMine ? 'ME' : message.senderName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: isMine ? colors.orangeText : colors.skyText,
                      fontWeight: FontWeight.w800,
                      letterSpacing: AppSpacing.labelTracking,
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: failed ? colors.error : barColor,
                      width: AppSpacing.chatBar,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: content,
                ),
              ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    left: AppSpacing.sm + AppSpacing.chatBar,
                  ),
                  child: status,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
