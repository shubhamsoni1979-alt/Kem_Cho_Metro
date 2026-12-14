import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/avatar_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_snack.dart';
import '../data/chat_message.dart';

/// Snapchat-style input bar: camera, a rounded "Chat" box whose mic turns
/// into a send arrow when there's text, my avatar sticker, and plus.
/// Camera, mic and plus are placeholders for now.
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.onSend,
    this.onSticker,
    this.myAvatar,
    this.enabled = true,
  });

  /// Returns true when the message was accepted.
  final Future<bool> Function(String text) onSend;
  final Future<bool> Function()? onSticker;
  final AvatarConfig? myAvatar;
  final bool enabled;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<bool> Function() action, {
    bool clear = false,
  }) async {
    if (_busy || !widget.enabled) return;
    setState(() => _busy = true);
    final ok = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && clear) _controller.clear();
  }

  void _soon(String what) => showAppSnack(context, '$what is coming soon.');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = widget.enabled;
    final avatar = widget.myAvatar;
    final onSticker = widget.onSticker;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Camera',
              onPressed: enabled ? () => _soon('Camera') : null,
              icon: const Icon(Icons.photo_camera_rounded),
            ),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.only(left: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        enabled: enabled,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: ChatMessage.maxLength,
                        maxLengthEnforcement: MaxLengthEnforcement.enforced,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: enabled ? 'Chat' : 'Chat is locked',
                          counterText: '',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _controller,
                      builder: (_, value, _) {
                        final hasText = value.text.trim().isNotEmpty;
                        if (!hasText) {
                          return IconButton(
                            tooltip: 'Voice note',
                            onPressed: enabled
                                ? () => _soon('Voice notes')
                                : null,
                            icon: const Icon(Icons.mic_rounded),
                          );
                        }
                        return IconButton(
                          tooltip: 'Send',
                          color: colors.orangeText,
                          onPressed: enabled && !_busy
                              ? () => _run(
                                  () => widget.onSend(_controller.text),
                                  clear: true,
                                )
                              : null,
                          icon: const Icon(Icons.send_rounded),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Send my avatar sticker',
              onPressed:
                  enabled && !_busy && onSticker != null && avatar != null
                  ? () => _run(onSticker)
                  : null,
              icon: avatar == null
                  ? const Icon(Icons.face_rounded)
                  : AppAvatar(config: avatar, size: AppAvatarSize.small),
            ),
            IconButton(
              tooltip: 'More',
              onPressed: enabled ? () => _soon('More options') : null,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
