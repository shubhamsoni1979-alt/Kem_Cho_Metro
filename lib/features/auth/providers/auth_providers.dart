import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/action_notifier.dart';
import '../../../core/utils/validators.dart';
import '../../../data/supabase_client.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)),
);

/// True when a user is signed in. `distinct` skips token-refresh events that
/// do not change the answer, so the auth gate does not rebuild needlessly.
final isSignedInProvider = StreamProvider<bool>(
  (ref) => ref.watch(authRepositoryProvider).watchSignedIn().distinct(),
);

/// What the user typed on the login screen.
@immutable
class LoginForm {
  const LoginForm({this.email = '', this.password = ''});

  final String email;
  final String password;

  /// Shown only once something is typed, so the form does not start red.
  String? get emailError => email.isEmpty ? null : Validators.email(email);

  bool get canSubmit => Validators.email(email) == null && password.isNotEmpty;
}

final loginFormProvider =
    NotifierProvider.autoDispose<LoginFormNotifier, LoginForm>(
      LoginFormNotifier.new,
    );

class LoginFormNotifier extends Notifier<LoginForm> {
  @override
  LoginForm build() => const LoginForm();

  void setEmail(String value) =>
      state = LoginForm(email: value, password: state.password);

  void setPassword(String value) =>
      state = LoginForm(email: state.email, password: value);
}

final loginControllerProvider =
    AsyncNotifierProvider.autoDispose<LoginController, void>(
      LoginController.new,
    );

class LoginController extends ActionNotifier {
  Future<bool> logIn(LoginForm form) => run(
    () => ref
        .read(authRepositoryProvider)
        .signIn(email: form.email, password: form.password),
  );
}

final logoutControllerProvider =
    AsyncNotifierProvider.autoDispose<LogoutController, void>(
      LogoutController.new,
    );

class LogoutController extends ActionNotifier {
  Future<bool> logOut() =>
      run(() => ref.read(authRepositoryProvider).signOut());
}
