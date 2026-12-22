import 'dart:async';

import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/features/auth/data/auth_repository.dart';
import 'package:kem_cho_metro/features/auth/data/profile.dart';
import 'package:kem_cho_metro/features/auth/data/profile_repository.dart';
import 'package:kem_cho_metro/features/checkin/data/checkin_repository.dart';
import 'package:kem_cho_metro/features/checkin/data/checkin_snapshot.dart';
import 'package:kem_cho_metro/features/dm/data/dm_repository.dart';
import 'package:kem_cho_metro/features/engagement/data/engagement.dart';
import 'package:kem_cho_metro/features/engagement/data/engagement_repository.dart';
import 'package:kem_cho_metro/features/friends/data/friend_entry.dart';
import 'package:kem_cho_metro/features/friends/data/friend_repository.dart';
import 'package:kem_cho_metro/features/ride/data/chat_message.dart';
import 'package:kem_cho_metro/features/safety/data/report_reason.dart';
import 'package:kem_cho_metro/features/safety/data/safety_repository.dart';
import 'package:kem_cho_metro/features/ride/data/chat_repository.dart';
import 'package:kem_cho_metro/features/ride/data/location_source.dart';
import 'package:kem_cho_metro/features/ride/data/ride_failure.dart';
import 'package:kem_cho_metro/features/ride/data/ride_repository.dart';
import 'package:kem_cho_metro/features/ride/data/ride_session.dart';
import 'package:kem_cho_metro/features/settings/data/account_privacy.dart';
import 'package:kem_cho_metro/features/settings/data/account_repository.dart';

/// Privacy switches and account deletion in memory.
class FakeAccountRepository implements AccountRepository {
  AccountPrivacy privacy = const AccountPrivacy();
  final List<AccountPrivacy> saves = [];
  int deletes = 0;
  Object? fetchError;
  Object? saveError;
  Object? deleteError;

  /// When set, saves and deletes wait for it.
  Completer<void>? gate;

  @override
  Future<AccountPrivacy> fetchPrivacy() async {
    final e = fetchError;
    if (e != null) throw e;
    return privacy;
  }

  @override
  Future<void> savePrivacy(AccountPrivacy value) async {
    await gate?.future;
    final e = saveError;
    if (e != null) throw e;
    saves.add(value);
    privacy = value;
  }

  @override
  Future<void> deleteAccount() async {
    await gate?.future;
    final e = deleteError;
    if (e != null) throw e;
    deletes++;
  }
}

/// In-memory auth for tests. Set [signInError] / [signUpOutcome] to steer it.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.takenNicknames = const {'riya'}});

  final Set<String> takenNicknames;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  bool _signedIn = false;

  Object? signInError;
  Object? signUpError;
  SignUpOutcome signUpOutcome = SignUpOutcome.confirmEmail;
  Map<String, Object>? lastSignUp;
  int availabilityChecks = 0;

  void setSignedIn(bool value) {
    _signedIn = value;
    _changes.add(value);
  }

  @override
  bool get isSignedIn => _signedIn;

  @override
  Stream<bool> watchSignedIn() async* {
    yield _signedIn;
    yield* _changes.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final error = signInError;
    if (error != null) throw error;
    setSignedIn(true);
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String nickname,
    required int avatarSeed,
  }) async {
    final error = signUpError;
    if (error != null) throw error;
    lastSignUp = {
      'email': email,
      'nickname': nickname,
      'avatar_seed': avatarSeed,
    };
    if (signUpOutcome == SignUpOutcome.signedIn) setSignedIn(true);
    return signUpOutcome;
  }

  @override
  Future<bool> isNicknameAvailable(String nickname) async {
    availabilityChecks++;
    return !takenNicknames.contains(nickname.toLowerCase());
  }

  @override
  Future<void> signOut() async => setSignedIn(false);
}

class FakeProfileRepository implements ProfileRepository {
  Profile profile = Profile(
    id: 'me',
    name: 'rider_1',
    avatarSeed: 4,
    createdAt: DateTime(2026),
  );
  Object? updateError;

  @override
  Future<Profile> fetchMyProfile() async => profile;

  @override
  Future<void> updateName(String name) async {
    final error = updateError;
    if (error != null) throw error;
    profile = Profile(
      id: profile.id,
      name: name,
      avatarSeed: profile.avatarSeed,
    );
  }

  @override
  Future<void> updateAvatar(AvatarConfig config) async {}
}

/// Check-ins in memory. Set [snapshot] / [fetchError] to steer it.
class FakeCheckinRepository implements CheckinRepository {
  CheckinSnapshot snapshot = CheckinSnapshot.empty;
  Object? fetchError;
  Object? checkInError;
  int fetches = 0;
  final List<int> checkIns = [];

  @override
  Future<CheckinSnapshot> fetch() async {
    fetches++;
    final error = fetchError;
    if (error != null) throw error;
    return snapshot;
  }

  @override
  Future<void> checkIn(int stationId) async {
    final error = checkInError;
    if (error != null) throw error;
    checkIns.add(stationId);
    snapshot = CheckinSnapshot(
      countsByStationId: {
        ...snapshot.countsByStationId,
        stationId: (snapshot.countsByStationId[stationId] ?? 0) + 1,
      },
      myStationId: stationId,
      ridersHere: snapshot.ridersHere,
    );
  }
}

class FakeFriendRepository implements FriendRepository {
  FakeFriendRepository({List<FriendEntry> entries = const []})
    : _entries = entries;

  final List<String> sent = [];
  final List<String> accepted = [];
  final List<String> removed = [];
  List<FriendEntry> _entries;
  final StreamController<List<FriendEntry>> _changes =
      StreamController<List<FriendEntry>>.broadcast();
  Object? error;
  Object? watchError;

  List<FriendEntry> get entries => _entries;

  /// Replaces the list, as a live update would.
  set entries(List<FriendEntry> value) {
    _entries = value;
    _changes.add(value);
  }

  @override
  Future<void> sendRequest(String userId) async {
    final e = error;
    if (e != null) throw e;
    sent.add(userId);
  }

  @override
  Stream<List<FriendEntry>> watchFriends() async* {
    final e = watchError;
    if (e != null) throw e;
    yield _entries;
    yield* _changes.stream;
  }

  @override
  Future<void> accept(String friendshipId) async {
    final e = error;
    if (e != null) throw e;
    accepted.add(friendshipId);
    _entries = [
      for (final x in _entries)
        if (x.friendshipId == friendshipId)
          FriendEntry(
            friendshipId: x.friendshipId,
            rider: x.rider,
            accepted: true,
            incoming: x.incoming,
            createdAt: x.createdAt,
          )
        else
          x,
    ];
  }

  @override
  Future<void> remove(String friendshipId) async {
    final e = error;
    if (e != null) throw e;
    removed.add(friendshipId);
    _entries = [
      for (final x in _entries)
        if (x.friendshipId != friendshipId) x,
    ];
  }
}

/// Private messages with paging. [history] is newest first.
class FakeDmRepository implements DmRepository {
  List<ChatMessage> history = [];
  final List<String> sent = [];
  final List<DateTime?> pageRequests = [];
  final StreamController<ChatMessage> _incoming =
      StreamController<ChatMessage>.broadcast();
  Object? fetchError;
  Object? olderError;
  Object? sendError;

  @override
  Future<List<ChatMessage>> fetchPage(
    String friendId, {
    DateTime? before,
    int limit = DmRepository.pageSize,
  }) async {
    pageRequests.add(before);
    final e = before == null ? fetchError : olderError;
    if (e != null) throw e;
    return history
        .where((m) => before == null || m.createdAt.isBefore(before))
        .take(limit)
        .toList();
  }

  @override
  Stream<ChatMessage> watchIncoming(String friendId) => _incoming.stream;

  @override
  Future<void> send({
    required String id,
    required String toUser,
    required MessageKind kind,
    String body = '',
  }) async {
    final e = sendError;
    if (e != null) throw e;
    sent.add(kind == MessageKind.text ? body : '[${kind.name}]');
  }

  /// The friend sends a message.
  void receive(ChatMessage message) => _incoming.add(message);
}

class FakeRideRepository implements RideRepository {
  RideSession? active;
  Object? fetchError;
  Object? startError;
  RideSession? next;
  int starts = 0;

  @override
  Future<RideSession?> fetchActive() async {
    final error = fetchError;
    if (error != null) throw error;
    return active;
  }

  @override
  Future<RideSession> startRide() async {
    starts++;
    final error = startError;
    if (error != null) throw error;
    return active = next!;
  }
}

class FakeLocationSource implements LocationSource {
  final List<SettingsFix> opened = [];

  @override
  Future<LocationReading> current() async =>
      const LocationReading(lat: 23, lng: 72.5, accuracy: 10, mocked: false);

  @override
  Future<void> openSettings(SettingsFix fix) async => opened.add(fix);
}

/// A live room in memory. Sent messages echo back like realtime would.
class FakeChatRepository implements ChatRepository {
  List<ChatMessage> messages = [];
  final StreamController<List<ChatMessage>> _changes =
      StreamController<List<ChatMessage>>.broadcast();
  final List<String> sent = [];
  int watchCalls = 0;
  Object? sendError;
  Object? watchError;

  /// When set, sends wait for it, to observe the "sending" state.
  Completer<void>? gate;

  @override
  Stream<List<ChatMessage>> watchRoom() async* {
    watchCalls++;
    final error = watchError;
    if (error != null) throw error;
    yield messages;
    yield* _changes.stream;
  }

  @override
  Future<void> send({
    required String id,
    required MessageKind kind,
    String body = '',
  }) async {
    await gate?.future;
    final error = sendError;
    if (error != null) throw error;
    sent.add(kind == MessageKind.text ? body : '[${kind.name}]');
    messages = [
      ChatMessage(
        id: id,
        userId: 'me',
        senderName: 'rider_1',
        avatar: AvatarConfig.fromSeed(4),
        body: body,
        kind: kind,
        createdAt: DateTime(2026, 12, 16, 8, 0),
      ),
      ...messages,
    ];
    _changes.add(messages);
  }

  /// Someone else's message arrives.
  void receive(ChatMessage message) {
    messages = [message, ...messages];
    _changes.add(messages);
  }
}

class FakeSafetyRepository implements SafetyRepository {
  Set<String> blocked = {};
  final List<(String, String?, ReportReason)> reports = [];
  Object? error;

  @override
  Future<void> block(String userId) async {
    final e = error;
    if (e != null) throw e;
    blocked = {...blocked, userId};
  }

  @override
  Future<Set<String>> fetchBlocked() async => blocked;

  @override
  Future<void> report({
    required String targetUserId,
    String? messageId,
    required ReportReason reason,
  }) async {
    final e = error;
    if (e != null) throw e;
    reports.add((targetUserId, messageId, reason));
  }
}

/// Streak, stamps and quests for tests.
class FakeEngagementRepository implements EngagementRepository {
  UserStats stats = UserStats.empty;
  Map<int, DateTime> stamps = {};
  DailyQuests quests = const DailyQuests();
  Object? error;
  int statsCalls = 0;

  @override
  Future<UserStats> fetchStats() async {
    statsCalls++;
    final e = error;
    if (e != null) throw e;
    return stats;
  }

  @override
  Future<Map<int, DateTime>> fetchStamps() async {
    final e = error;
    if (e != null) throw e;
    return stamps;
  }

  @override
  Future<DailyQuests> fetchQuests() async {
    final e = error;
    if (e != null) throw e;
    return quests;
  }
}
