import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/uuid.dart';
import '../../../core/utils/word_filter.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/profile_providers.dart';
import '../../home/providers/timetable_providers.dart';
import '../../safety/providers/safety_providers.dart';
import '../data/chat_message.dart';
import '../data/chat_repository.dart';
import 'ride_providers.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => SupabaseChatRepository(ref.watch(supabaseClientProvider)),
);

/// Messages from the server, newest first. Empty while the room is locked.
final roomMessagesProvider = StreamProvider.autoDispose<List<ChatMessage>>((
  ref,
) {
  final open = ref.watch(activeRideProvider.select((s) => s.value != null));
  if (!open) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchRoom();
}, retry: (_, _) => null);

/// My messages that the server hasn't sent back yet (sending or failed).
final pendingMessagesProvider =
    NotifierProvider.autoDispose<ChatSender, List<ChatMessage>>(ChatSender.new);

/// The room as shown: server messages plus my pending ones, newest first.
/// Riders I blocked and messages I reported disappear at once (the server
/// filters them too, on the next load).
final chatListProvider = Provider.autoDispose<AsyncValue<List<ChatMessage>>>((
  ref,
) {
  final server = ref.watch(roomMessagesProvider);
  final pending = ref.watch(pendingMessagesProvider);
  final blocked = ref.watch(blockedUsersProvider).value ?? const {};
  final reported = ref.watch(reportedMessagesProvider);
  return server.whenData((messages) {
    final saved = {for (final m in messages) m.id};
    final all = [...pending.where((m) => !saved.contains(m.id)), ...messages];
    if (pending.isNotEmpty) {
      all.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    if (blocked.isEmpty && reported.isEmpty) return all;
    return [
      for (final m in all)
        if (!blocked.contains(m.userId) && !reported.contains(m.id)) m,
    ];
  });
});

/// Why [text] can't be sent, or null if it's fine. The server checks the
/// same rules; this is for instant feedback.
String? messageProblem(String text, {required bool isNewAccount}) {
  if (WordFilter.containsBlocked(text)) {
    return "That message has words that aren't allowed.";
  }
  if (isNewAccount && WordFilter.containsLink(text)) {
    return "New accounts can't share links in the first 24 hours.";
  }
  return null;
}

/// Sends messages with an instant "sending" copy, and retries failed ones.
class ChatSender extends Notifier<List<ChatMessage>> {
  /// The client waits this long between sends; the server enforces it too.
  static const Duration gap = Duration(seconds: 1);

  /// The gap for accounts in their first 24 hours.
  static const Duration newAccountGap = Duration(seconds: 3);

  DateTime? _lastSend;

  @override
  List<ChatMessage> build() {
    // Drop copies once the server has them.
    ref.listen(roomMessagesProvider, (_, next) {
      final saved = {for (final m in next.value ?? const <ChatMessage>[]) m.id};
      if (state.any((m) => saved.contains(m.id))) {
        state = [
          for (final m in state)
            if (!saved.contains(m.id)) m,
        ];
      }
    });
    return const [];
  }

  /// Returns false when there's nothing to send or no profile yet.
  Future<bool> send(String text) async {
    final body = text.trim();
    if (body.isEmpty || body.length > ChatMessage.maxLength) return false;
    final me = ref.read(myProfileProvider).value;
    final isNew = me?.isNewAt(ref.read(clockProvider)()) ?? true;
    if (messageProblem(body, isNewAccount: isNew) != null) return false;
    return _queue(MessageKind.text, body);
  }

  /// Sends my avatar as a sticker.
  Future<bool> sendSticker() => _queue(MessageKind.sticker, '');

  Future<bool> _queue(MessageKind kind, String body) async {
    final me = ref.read(myProfileProvider).value;
    if (me == null) return false;
    final message = ChatMessage(
      id: uuidV4(),
      userId: me.id,
      senderName: me.name,
      avatar: me.avatar,
      body: body,
      kind: kind,
      createdAt: ref.read(clockProvider)(),
      status: SendStatus.sending,
    );
    state = [message, ...state];
    unawaited(_deliver(message));
    return true;
  }

  Future<void> retry(String id) async {
    final index = state.indexWhere((m) => m.id == id);
    if (index < 0 || state[index].status != SendStatus.failed) return;
    final message = state[index].copyWith(status: SendStatus.sending);
    _replace(message);
    await _deliver(message);
  }

  Future<void> _deliver(ChatMessage message) async {
    // Space sends at least [gap] apart (client-side debounce).
    final now = ref.read(clockProvider)();
    final isNew = ref.read(myProfileProvider).value?.isNewAt(now) ?? true;
    final last = _lastSend;
    final earliest = last == null ? now : last.add(isNew ? newAccountGap : gap);
    final at = earliest.isAfter(now) ? earliest : now;
    _lastSend = at;
    final wait = at.difference(now);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    try {
      await ref
          .read(chatRepositoryProvider)
          .send(id: message.id, kind: message.kind, body: message.body);
      // Shown as sent until the live copy arrives and replaces it.
      if (ref.mounted) _replace(message.copyWith(status: SendStatus.sent));
    } on Object {
      if (ref.mounted) _replace(message.copyWith(status: SendStatus.failed));
    }
  }

  void _replace(ChatMessage message) {
    state = [
      for (final m in state)
        if (m.id == message.id) message else m,
    ];
  }
}
