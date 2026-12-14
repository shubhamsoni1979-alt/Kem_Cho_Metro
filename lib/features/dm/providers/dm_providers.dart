import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/send_spacer.dart';
import '../../../core/utils/uuid.dart';
import '../../../data/supabase_client.dart';
import '../../auth/providers/profile_providers.dart';
import '../../home/data/map_presence.dart';
import '../../home/providers/timetable_providers.dart';
import '../../ride/data/chat_message.dart';
import '../../ride/providers/chat_providers.dart';
import '../data/dm_repository.dart';

final dmRepositoryProvider = Provider<DmRepository>(
  (ref) => SupabaseDmRepository(ref.watch(supabaseClientProvider)),
);

/// A private chat as shown.
@immutable
class DmThreadState {
  const DmThreadState({
    this.messages = const [],
    this.hasMore = false,
    this.loadingOlder = false,
    this.olderFailed = false,
  });

  /// Newest first, including my messages still on their way.
  final List<ChatMessage> messages;

  /// The server may have older messages than the oldest one here.
  final bool hasMore;
  final bool loadingOlder;

  /// Loading older messages failed; they load again only on Retry.
  final bool olderFailed;

  DmThreadState copyWith({
    List<ChatMessage>? messages,
    bool? hasMore,
    bool? loadingOlder,
    bool? olderFailed,
  }) => DmThreadState(
    messages: messages ?? this.messages,
    hasMore: hasMore ?? this.hasMore,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    olderFailed: olderFailed ?? this.olderFailed,
  );

  @override
  bool operator ==(Object other) =>
      other is DmThreadState &&
      listEquals(other.messages, messages) &&
      other.hasMore == hasMore &&
      other.loadingOlder == loadingOlder &&
      other.olderFailed == olderFailed;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(messages), hasMore, loadingOlder, olderFailed);
}

/// My chat with one friend: the newest page, live arrivals, older pages on
/// demand, and sending with an instant "sending" copy.
final dmThreadProvider = AsyncNotifierProvider.autoDispose
    .family<DmThread, DmThreadState, MapRider>(
      DmThread.new,
      retry: (_, _) => null,
    );

class DmThread extends AsyncNotifier<DmThreadState> {
  DmThread(this.friend);

  final MapRider friend;

  /// Longest message, matching the database check.
  static const int maxLength = 500;

  final SendSpacer _spacer = SendSpacer();

  /// Arrivals before the first page loaded.
  final List<ChatMessage> _early = [];

  DmRepository get _repo => ref.read(dmRepositoryProvider);

  @override
  Future<DmThreadState> build() async {
    final repo = ref.watch(dmRepositoryProvider);
    _early.clear();
    final sub = repo.watchIncoming(friend.id).listen(_onIncoming);
    ref.onDispose(sub.cancel);
    final page = await repo.fetchPage(friend.id);
    final ids = {for (final m in page) m.id};
    return DmThreadState(
      messages: [
        for (final m in _early.reversed)
          if (!ids.contains(m.id)) m,
        for (final m in page) _dress(m),
      ],
      hasMore: page.length >= DmRepository.pageSize,
    );
  }

  /// Fills in the sender's name and avatar.
  ChatMessage _dress(ChatMessage m) {
    if (m.userId == friend.id) {
      return m.copyWith(senderName: friend.name, avatar: friend.avatar);
    }
    final me = ref.read(myProfileProvider).value;
    return me == null ? m : m.copyWith(senderName: me.name, avatar: me.avatar);
  }

  void _onIncoming(ChatMessage message) {
    final m = _dress(message);
    final current = state.value;
    if (current == null) {
      _early.add(m);
      return;
    }
    if (current.messages.any((x) => x.id == m.id)) return;
    state = AsyncData(current.copyWith(messages: [m, ...current.messages]));
  }

  /// Loads the page before the oldest message, if there is one.
  Future<void> loadOlder() async {
    final current = state.value;
    if (current == null ||
        !current.hasMore ||
        current.loadingOlder ||
        current.olderFailed ||
        current.messages.isEmpty) {
      return;
    }
    state = AsyncData(current.copyWith(loadingOlder: true));
    try {
      final page = await _repo.fetchPage(
        friend.id,
        before: current.messages.last.createdAt,
      );
      if (!ref.mounted) return;
      final now = state.requireValue;
      final ids = {for (final m in now.messages) m.id};
      state = AsyncData(
        now.copyWith(
          messages: [
            ...now.messages,
            for (final m in page)
              if (!ids.contains(m.id)) _dress(m),
          ],
          hasMore: page.length >= DmRepository.pageSize,
          loadingOlder: false,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      state = AsyncData(
        state.requireValue.copyWith(loadingOlder: false, olderFailed: true),
      );
    }
  }

  /// Tries the older page again after it failed.
  Future<void> retryOlder() {
    final current = state.value;
    if (current == null) return Future.value();
    state = AsyncData(current.copyWith(olderFailed: false));
    return loadOlder();
  }

  /// Returns false when there's nothing to send or no profile yet.
  Future<bool> send(String text) async {
    final body = text.trim();
    if (body.isEmpty || body.length > maxLength) return false;
    final me = ref.read(myProfileProvider).value;
    final isNew = me?.isNewAt(ref.read(clockProvider)()) ?? true;
    if (messageProblem(body, isNewAccount: isNew) != null) return false;
    return _queue(MessageKind.text, body);
  }

  /// Sends my avatar as a sticker.
  Future<bool> sendSticker() => _queue(MessageKind.sticker, '');

  Future<bool> _queue(MessageKind kind, String body) async {
    final me = ref.read(myProfileProvider).value;
    final current = state.value;
    if (me == null || current == null) return false;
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
    state = AsyncData(
      current.copyWith(messages: [message, ...current.messages]),
    );
    unawaited(_deliver(message));
    return true;
  }

  Future<void> retry(String id) async {
    final message = state.value?.messages
        .where((m) => m.id == id && m.status == SendStatus.failed)
        .firstOrNull;
    if (message == null) return;
    final again = message.copyWith(status: SendStatus.sending);
    _replace(again);
    await _deliver(again);
  }

  Future<void> _deliver(ChatMessage message) async {
    final now = ref.read(clockProvider)();
    final isNew = ref.read(myProfileProvider).value?.isNewAt(now) ?? true;
    final wait = _spacer.waitFor(
      now,
      isNew ? ChatSender.newAccountGap : ChatSender.gap,
    );
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (!ref.mounted) return;
    try {
      await _repo.send(
        id: message.id,
        toUser: friend.id,
        kind: message.kind,
        body: message.body,
      );
      if (ref.mounted) _replace(message.copyWith(status: SendStatus.sent));
    } on Object {
      if (ref.mounted) _replace(message.copyWith(status: SendStatus.failed));
    }
  }

  void _replace(ChatMessage message) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        messages: [
          for (final m in current.messages)
            if (m.id == message.id) message else m,
        ],
      ),
    );
  }
}
