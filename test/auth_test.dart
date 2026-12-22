import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/app.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/core/utils/validators.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:kem_cho_metro/features/auth/data/auth_repository.dart';
import 'package:kem_cho_metro/features/auth/data/profile_repository.dart';
import 'package:kem_cho_metro/features/auth/providers/auth_providers.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/auth/providers/sign_up_providers.dart';
import 'package:kem_cho_metro/features/auth/screens/login_screen.dart';
import 'package:kem_cho_metro/features/auth/screens/sign_up_screen.dart';
import 'package:kem_cho_metro/features/checkin/providers/checkin_providers.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:kem_cho_metro/features/settings/data/consent_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

Widget _screen(Widget child, FakeAuthRepository auth) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
  child: MaterialApp(theme: AppTheme.light, home: child),
);

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.email('nope'), isNotNull);
      expect(Validators.email(''), isNotNull);
    });
    test('password needs 8 characters', () {
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
    });
    test('nickname: 3-16 letters, numbers, underscore', () {
      expect(Validators.nickname('ab'), isNotNull);
      expect(Validators.nickname('riya_07'), isNull);
      expect(Validators.nickname('riya 07'), isNotNull);
      expect(Validators.nickname('a' * 17), isNotNull);
    });
  });

  group('Friendly errors', () {
    test('auth errors map to clear messages, never raw text', () {
      expect(
        SupabaseAuthRepository.mapError(
          const AuthApiException('x', code: 'invalid_credentials'),
        ),
        SupabaseAuthRepository.wrongCredentials,
      );
      expect(
        SupabaseAuthRepository.mapError(
          const AuthApiException('x', code: 'user_already_exists'),
        ),
        SupabaseAuthRepository.emailTaken,
      );
      expect(
        SupabaseAuthRepository.mapError(AuthRetryableFetchException()),
        AppFailure.network,
      );
      expect(
        SupabaseAuthRepository.mapError(Exception('boom')),
        AppFailure.unknown,
      );
    });
    test('duplicate nickname on profile update', () {
      expect(
        SupabaseProfileRepository.mapError(
          const PostgrestException(message: 'dup', code: '23505'),
        ),
        SupabaseProfileRepository.nicknameTaken,
      );
    });
  });

  group('Sign-up form', () {
    late ProviderContainer container;
    late FakeAuthRepository auth;

    setUp(() {
      auth = FakeAuthRepository();
      container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
      );
      // Keep the auto-dispose form alive for the whole test.
      container.listen(signUpFormProvider, (_, _) {});
    });
    tearDown(() => container.dispose());

    test('nickname check waits for a pause in typing', () async {
      final form = container.read(signUpFormProvider.notifier);
      for (final partial in ['riy', 'riya_', 'riya_x']) {
        form.setNickname(partial);
      }
      expect(
        container.read(signUpFormProvider).nicknameStatus,
        NicknameStatus.checking,
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(auth.availabilityChecks, 1);
      expect(
        container.read(signUpFormProvider).nicknameStatus,
        NicknameStatus.available,
      );
    });

    test('taken nickname blocks submit with a clear error', () async {
      final form = container.read(signUpFormProvider.notifier)
        ..setEmail('a@b.co')
        ..setPassword('password1')
        ..setAccepted(true)
        ..setNickname('Riya');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final state = container.read(signUpFormProvider);
      expect(state.nicknameError, contains('taken'));
      expect(state.canSubmit, isFalse);

      form.setNickname('riya_2');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(container.read(signUpFormProvider).canSubmit, isTrue);
    });

    test('submit needs the 18+ checkbox', () async {
      container.read(signUpFormProvider.notifier)
        ..setEmail('a@b.co')
        ..setPassword('password1')
        ..setNickname('new_rider');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(container.read(signUpFormProvider).canSubmit, isFalse);
    });
  });

  testWidgets('Login shows a friendly message for a wrong password', (
    tester,
  ) async {
    final auth = FakeAuthRepository()
      ..signInError = SupabaseAuthRepository.wrongCredentials;
    await tester.pumpWidget(_screen(const LoginScreen(), auth));

    Finder loginButton() => find.widgetWithText(FilledButton, 'Log in');
    expect(tester.widget<FilledButton>(loginButton()).onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'a@b.co');
    await tester.enterText(find.byType(TextField).at(1), 'wrongpass');
    await tester.pump();
    await tester.tap(loginButton());
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('Sign-up sends nickname and avatar, then asks to confirm email', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final auth = FakeAuthRepository();
    await tester.pumpWidget(
      _screen(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SignUpScreen()),
              ),
              child: const Text('go'),
            ),
          ),
        ),
        auth,
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'new@rider.in');
    await tester.enterText(fields.at(1), 'password1');
    await tester.enterText(fields.at(2), 'metro_fan');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.bySemanticsLabel('Avatar 7'));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(auth.lastSignUp, {
      'email': 'new@rider.in',
      'nickname': 'metro_fan',
      'avatar_seed': 6,
    });
    expect(find.textContaining('Check your email'), findsOneWidget);
    expect(find.byType(SignUpScreen), findsNothing);
  });

  testWidgets('Signing out from Profile returns to Login', (tester) async {
    SharedPreferences.setMockInitialValues({
      ConsentRepository.key: ConsentRepository.version,
    });
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository()..setSignedIn(true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
          checkinRepositoryProvider.overrideWithValue(FakeCheckinRepository()),
        ],
        child: const KemChoMetroApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('rider_1'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
