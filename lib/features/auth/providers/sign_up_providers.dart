import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/utils/validators.dart';
import '../data/auth_repository.dart';
import 'auth_providers.dart';

/// Result of the live "is this nickname free?" check.
enum NicknameStatus { idle, checking, available, taken }

/// Everything on the sign-up screen.
@immutable
class SignUpForm {
  const SignUpForm({
    this.email = '',
    this.password = '',
    this.nickname = '',
    this.avatarSeed = 0,
    this.accepted = false,
    this.nicknameStatus = NicknameStatus.idle,
  });

  /// Number of avatar seeds offered in the picker.
  static const int seedCount = 12;

  final String email;
  final String password;
  final String nickname;
  final int avatarSeed;
  final bool accepted;
  final NicknameStatus nicknameStatus;

  // Errors appear only once the field has text, so the form does not start
  // red.
  String? get emailError => email.isEmpty ? null : Validators.email(email);
  String? get passwordError =>
      password.isEmpty ? null : Validators.password(password);
  String? get nicknameError {
    if (nickname.isEmpty) return null;
    return Validators.nickname(nickname) ??
        (nicknameStatus == NicknameStatus.taken
            ? 'That nickname is taken. Try another one.'
            : null);
  }

  /// If the live check fails (e.g. offline) the server still rejects
  /// duplicates on submit, so only a confirmed "taken" blocks the button.
  bool get canSubmit =>
      Validators.email(email) == null &&
      Validators.password(password) == null &&
      Validators.nickname(nickname) == null &&
      nicknameStatus != NicknameStatus.taken &&
      nicknameStatus != NicknameStatus.checking &&
      accepted;

  SignUpForm copyWith({
    String? email,
    String? password,
    String? nickname,
    int? avatarSeed,
    bool? accepted,
    NicknameStatus? nicknameStatus,
  }) {
    return SignUpForm(
      email: email ?? this.email,
      password: password ?? this.password,
      nickname: nickname ?? this.nickname,
      avatarSeed: avatarSeed ?? this.avatarSeed,
      accepted: accepted ?? this.accepted,
      nicknameStatus: nicknameStatus ?? this.nicknameStatus,
    );
  }
}

final signUpFormProvider =
    NotifierProvider.autoDispose<SignUpFormNotifier, SignUpForm>(
      SignUpFormNotifier.new,
    );

class SignUpFormNotifier extends Notifier<SignUpForm> {
  final Debouncer _debouncer = Debouncer();

  @override
  SignUpForm build() {
    ref.onDispose(_debouncer.dispose);
    return const SignUpForm();
  }

  void setEmail(String value) => state = state.copyWith(email: value);
  void setPassword(String value) => state = state.copyWith(password: value);
  void setAvatarSeed(int seed) => state = state.copyWith(avatarSeed: seed);
  void setAccepted(bool value) => state = state.copyWith(accepted: value);

  /// Checks availability once the user pauses typing.
  void setNickname(String value) {
    final valid = Validators.nickname(value) == null;
    state = state.copyWith(
      nickname: value,
      nicknameStatus: valid ? NicknameStatus.checking : NicknameStatus.idle,
    );
    if (valid) _debouncer.run(() => _check(value));
  }

  Future<void> _check(String nickname) async {
    NicknameStatus status;
    try {
      final free = await ref
          .read(authRepositoryProvider)
          .isNicknameAvailable(nickname);
      status = free ? NicknameStatus.available : NicknameStatus.taken;
    } on Object {
      status = NicknameStatus.idle; // Offline: let the server decide.
    }
    // Ignore answers for a nickname the user has already changed.
    if (ref.mounted && state.nickname == nickname) {
      state = state.copyWith(nicknameStatus: status);
    }
  }
}

final signUpControllerProvider =
    AsyncNotifierProvider.autoDispose<SignUpController, void>(
      SignUpController.new,
    );

class SignUpController extends ActionNotifier {
  /// Returns the outcome, or null if sign-up failed (see the error state).
  Future<SignUpOutcome?> signUp(SignUpForm form) async {
    SignUpOutcome? outcome;
    final ok = await run(() async {
      outcome = await ref
          .read(authRepositoryProvider)
          .signUp(
            email: form.email,
            password: form.password,
            nickname: form.nickname,
            avatarSeed: form.avatarSeed,
          );
    });
    return ok ? outcome : null;
  }
}
