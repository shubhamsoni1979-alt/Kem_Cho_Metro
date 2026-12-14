import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/chat_message.dart';

/// Text box and send button. Send is off while the box is empty or the
/// room is locked; the box clears when a message goes out.
class ChatComposer extends StatefulWidget {
  const ChatComposer({super.key, required this.onSend, this.enabled = true});

  /// Returns true when the message was accepted.
  final Future<bool> Function(String text) onSend;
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

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty || _busy) return;
    setState(() => _busy = true);
    final ok = await widget.onSend(text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: widget.enabled,
                minLines: 1,
                maxLines: 4,
                maxLength: ChatMessage.maxLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: widget.enabled
                      ? 'Message the ride room'
                      : 'Chat is locked',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (_, value, _) {
                final canSend =
                    widget.enabled && !_busy && value.text.trim().isNotEmpty;
                return IconButton.filled(
                  tooltip: 'Send',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: colors.orange,
                    foregroundColor: colors.onOrange,
                    disabledBackgroundColor: colors.card,
                    disabledForegroundColor: colors.muted,
                  ),
                  onPressed: canSend ? _send : null,
                  icon: const Icon(Icons.send_rounded),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
