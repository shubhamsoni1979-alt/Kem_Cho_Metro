import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/chat_message.dart';
import 'chat_message_row.dart';

/// Messages, newest at the bottom, for the ride room and private chats.
///
/// New arrivals never push what I'm reading: messages newer than the one
/// that was newest when the list first showed are laid out in a sliver
/// below it (the scroll view's center). While I'm scrolled up, a
/// "N new messages" button takes me down. Older pages, if any, load when I
/// scroll near the top ([onNearTop]).
class ChatMessageList extends StatefulWidget {
  const ChatMessageList({
    super.key,
    required this.messages,
    required this.myId,
    required this.onRetry,
    this.onLongPress,
    this.onNearTop,
    this.top,
  });

  /// Newest first.
  final List<ChatMessage> messages;
  final String? myId;
  final void Function(String id) onRetry;

  /// Actions on someone else's message (report, block).
  final void Function(ChatMessage message)? onLongPress;

  /// Called when the oldest message is close; the caller loads more.
  final VoidCallback? onNearTop;

  /// Shown above the oldest message, e.g. a spinner while older ones load.
  final Widget? top;

  @override
  State<ChatMessageList> createState() => _ChatMessageListState();
}

class _ChatMessageListState extends State<ChatMessageList> {
  /// A new run starts after this much quiet, even from the same sender.
  static const Duration _runGap = Duration(minutes: 5);

  final ScrollController _scroll = ScrollController();
  final Key _centerKey = UniqueKey();

  /// Messages that arrived while I was scrolled up.
  int _unseen = 0;

  /// The newest message when the list opened (see the class comment).
  String? _anchorId;

  /// Distance from the newest message, in pixels.
  double get _fromBottom => _scroll.hasClients
      ? _scroll.offset - _scroll.position.minScrollExtent
      : 0;

  bool get _nearBottom => _fromBottom <= AppSpacing.nearBottom;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _checkTop();
  }

  @override
  void didUpdateWidget(ChatMessageList old) {
    super.didUpdateWidget(old);
    final before = old.messages.firstOrNull;
    final after = widget.messages.firstOrNull;
    if (after != null && before != null && before.id != after.id) {
      if (after.userId == widget.myId || _nearBottom) {
        // Follow the conversation, or my own message.
        WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
      } else {
        _unseen++;
      }
    }
    _checkTop();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_unseen > 0 && _nearBottom) setState(() => _unseen = 0);
    if (_scroll.position.extentAfter <= AppSpacing.nearBottom) {
      widget.onNearTop?.call();
    }
  }

  /// When everything fits on screen there is no scrolling to trigger
  /// [ChatMessageList.onNearTop], so ask after layout.
  void _checkTop() {
    if (widget.onNearTop == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_scroll.position.extentAfter <= AppSpacing.nearBottom) {
        widget.onNearTop?.call();
      }
    });
  }

  void _toBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.minScrollExtent,
      duration: kThemeAnimationDuration,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = widget.messages;
    // Everything from the anchor back is "settled"; newer is below it.
    var anchor = messages.indexWhere((m) => m.id == _anchorId);
    if (anchor < 0) {
      anchor = 0;
      _anchorId = messages.firstOrNull?.id;
    }
    final top = widget.top;
    final olderCount = messages.length - anchor;

    Widget row(int i) {
      final m = messages[i];
      final older = i + 1 < messages.length ? messages[i + 1] : null;
      final startsGroup =
          older == null ||
          older.userId != m.userId ||
          m.createdAt.difference(older.createdAt) > _runGap;
      final isMine = m.userId == widget.myId;
      final onLongPress = widget.onLongPress;
      return ChatMessageRow(
        key: ValueKey(m.id),
        message: m,
        isMine: isMine,
        startsGroup: startsGroup,
        onRetry: () => widget.onRetry(m.id),
        onLongPress: isMine || onLongPress == null
            ? null
            : () => onLongPress(m),
      );
    }

    const sidePadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.screenHorizontal,
    );
    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          // Newest at the bottom.
          reverse: true,
          center: _centerKey,
          slivers: [
            // Newer than the anchor, oldest first, growing downwards.
            SliverPadding(
              padding: sidePadding.copyWith(bottom: AppSpacing.sm),
              sliver: SliverList.builder(
                itemCount: anchor,
                itemBuilder: (_, j) => row(anchor - 1 - j),
              ),
            ),
            // The anchor and older, newest first, growing upwards; [top]
            // sits above the oldest.
            SliverPadding(
              key: _centerKey,
              padding: sidePadding.copyWith(top: AppSpacing.sm),
              sliver: SliverList.builder(
                itemCount: olderCount + (top == null ? 0 : 1),
                itemBuilder: (_, j) => j < olderCount ? row(anchor + j) : top,
              ),
            ),
          ],
        ),
        if (_unseen > 0)
          Positioned(
            bottom: AppSpacing.sm,
            left: 0,
            right: 0,
            child: Center(
              child: _NewMessagesButton(count: _unseen, onPressed: _toBottom),
            ),
          ),
      ],
    );
  }
}

class _NewMessagesButton extends StatelessWidget {
  const _NewMessagesButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: colors.orange,
        foregroundColor: colors.onOrange,
        minimumSize: const Size(0, AppSpacing.minTouchTarget),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.arrow_downward_rounded),
      label: Text(count == 1 ? '1 new message' : '$count new messages'),
    );
  }
}
