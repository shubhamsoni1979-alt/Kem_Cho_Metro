import 'dart:async';

import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/features/auth/data/auth_repository.dart';
import 'package:kem_cho_metro/features/auth/data/profile.dart';
import 'package:kem_cho_metro/features/auth/data/profile_repository.dart';
import 'package:kem_cho_metro/features/checkin/data/checkin_repository.dart';
import 'package:kem_cho_metro/features/checkin/data/checkin_snapshot.dart';
import 'package:kem_cho_metro/features/friends/data/friend_repository.dart';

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
  Profile profile = const Profile(id: 'me', name: 'rider_1', avatarSeed: 4);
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
  final List<String> sent = [];
  Object? error;

  @override
  Future<void> sendRequest(String userId) async {
    final e = error;
    if (e != null) throw e;
    sent.add(userId);
  }
}
