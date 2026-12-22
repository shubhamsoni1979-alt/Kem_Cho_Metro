import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/app.dart';
import 'package:kem_cho_metro/core/config/links.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/data/local_storage.dart';
import 'package:kem_cho_metro/features/auth/providers/auth_providers.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/auth/screens/login_screen.dart';
import 'package:kem_cho_metro/features/checkin/providers/checkin_providers.dart';
import 'package:kem_cho_metro/features/game/data/game_repository.dart';
import 'package:kem_cho_metro/features/safety/providers/safety_providers.dart';
import 'package:kem_cho_metro/features/settings/data/account_privacy.dart';
import 'package:kem_cho_metro/features/settings/data/account_repository.dart';
import 'package:kem_cho_metro/features/settings/data/consent_repository.dart';
import 'package:kem_cho_metro/features/settings/providers/account_providers.dart';
import 'package:kem_cho_metro/features/settings/screens/consent_screen.dart';
import 'package:kem_cho_metro/features/settings/screens/settings_screen.dart';
import 'package:kem_cho_metro/features/settings/widgets/delete_account_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

void main() {
  late FakeAccountRepository account;
  late FakeAuthRepository auth;

  setUp(() {
    account = FakeAccountRepository();
    auth = FakeAuthRepository()..setSignedIn(true);
  });

  void useSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('data', () {
    test('privacy reads and writes the profile columns', () {
      final p = AccountPrivacy.fromMap(const {
        'ride_quietly': true,
        'receive_requests': 'nobody',
      });
      expect(p.rideQuietly, isTrue);
      expect(p.receiveRequests, isFalse);
      expect(p.toMap(), {'ride_quietly': true, 'receive_requests': 'nobody'});
      expect(const AccountPrivacy().toMap(), {
        'ride_quietly': false,
        'receive_requests': 'everyone',
      });
    });

    test('mail links keep spaces and line breaks', () {
      expect(Links.reportBug.scheme, 'mailto');
      expect(Links.reportBug.path, Links.contactEmail);
      expect(Links.reportBug.toString(), isNot(contains('+')));
      expect(
        Links.reportBug.toString(),
        contains('subject=Kem%20Cho%20Metro%20bug%20report'),
      );
      expect(Links.reportBug.toString(), contains('%0A'));
    });

    test('searching for a game while riding quietly says why', () {
      expect(
        SupabaseGameRepository.mapError(
          const PostgrestException(message: 'riding_quietly'),
        ),
        SupabaseGameRepository.ridingQuietly,
      );
    });
  });

  group('settings screen', () {
    Future<void> pump(
      WidgetTester tester, {
      Size size = const Size(412, 1000),
      ThemeData? theme,
      double textScale = 1,
    }) async {
      useSize(tester, size);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(account),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: MaterialApp(
            theme: theme ?? AppTheme.light,
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: textScale,
              maxScaleFactor: textScale,
              child: child!,
            ),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    bool isOn(WidgetTester tester, String label) => tester
        .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label))
        .value;

    Future<void> openDialog(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Delete account'));
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
    }

    final confirm = find.widgetWithText(FilledButton, 'Delete account');
    bool canDelete(WidgetTester tester) =>
        tester.widget<FilledButton>(confirm).onPressed != null;

    testWidgets('switches save each choice', (tester) async {
      await pump(tester);
      expect(isOn(tester, 'Ride quietly'), isFalse);
      expect(isOn(tester, 'Receive friend requests'), isTrue);

      await tester.tap(find.text('Ride quietly'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Receive friend requests'));
      await tester.pumpAndSettle();

      expect(
        account.privacy,
        const AccountPrivacy(rideQuietly: true, receiveRequests: false),
      );
      expect(find.text('Nobody can send you a request.'), findsOneWidget);
    });

    testWidgets('a switch moves at once and quick taps keep the last choice', (
      tester,
    ) async {
      account.gate = Completer<void>();
      await pump(tester);
      await tester.tap(find.text('Ride quietly'));
      await tester.pump();
      expect(isOn(tester, 'Ride quietly'), isTrue);
      await tester.tap(find.text('Ride quietly'));
      await tester.pump();
      account.gate!.complete();
      await tester.pumpAndSettle();
      expect(account.saves.map((p) => p.rideQuietly), [true, false]);
      expect(isOn(tester, 'Ride quietly'), isFalse);
    });

    testWidgets('a failed save moves the switch back and says so', (
      tester,
    ) async {
      account.saveError = AppFailure.network;
      await pump(tester);
      await tester.tap(find.text('Ride quietly'));
      await tester.pumpAndSettle();
      expect(isOn(tester, 'Ride quietly'), isFalse);
      expect(find.text(AppFailure.network.message), findsOneWidget);
    });

    testWidgets('load error offers Retry; delete stays reachable', (
      tester,
    ) async {
      account.fetchError = AppFailure.network;
      await pump(tester);
      expect(find.text("Couldn't load your privacy choices"), findsOneWidget);
      expect(find.text('Delete account'), findsOneWidget);

      account.fetchError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Ride quietly'), findsOneWidget);
    });

    testWidgets('all links are listed', (tester) async {
      await pump(tester);
      for (final label in const [
        'Terms',
        'Privacy Policy',
        'Community rules',
        'Contact us',
        'Report a bug',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('delete needs exactly DELETE; Cancel deletes nothing', (
      tester,
    ) async {
      await pump(tester);
      await openDialog(tester);
      expect(canDelete(tester), isFalse);
      for (final wrong in const ['delete', 'DELET', 'DELETE ME']) {
        await tester.enterText(find.byType(TextField), wrong);
        await tester.pump();
        expect(canDelete(tester), isFalse, reason: wrong);
      }
      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pump();
      expect(canDelete(tester), isTrue);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(DeleteAccountDialog), findsNothing);
      expect(account.deletes, 0);
      expect(auth.isSignedIn, isTrue);
    });

    testWidgets('a failed delete explains, stays signed in, can be retried', (
      tester,
    ) async {
      account.deleteError = SupabaseAccountRepository.deleteFailed;
      await pump(tester);
      await openDialog(tester);
      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pump();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(
        find.text(SupabaseAccountRepository.deleteFailed.message),
        findsOneWidget,
      );
      expect(auth.isSignedIn, isTrue);
      expect(canDelete(tester), isTrue);
    });

    testWidgets('the dialog cannot be closed while deleting', (tester) async {
      account.gate = Completer<void>();
      await pump(tester);
      await openDialog(tester);
      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pump();
      await tester.tap(confirm);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(DeleteAccountDialog), findsOneWidget);

      account.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(DeleteAccountDialog), findsNothing);
      expect(account.deletes, 1);
    });

    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('fits 360x640 at 1.3x text, $name', (tester) async {
        await pump(
          tester,
          size: const Size(360, 640),
          theme: theme,
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
        await openDialog(tester);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  });

  group('whole app', () {
    Future<SharedPreferences> pumpApp(
      WidgetTester tester, {
      required Map<String, Object> prefs,
      Size size = const Size(412, 1000),
    }) async {
      useSize(tester, size);
      SharedPreferences.setMockInitialValues(prefs);
      final stored = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(stored),
            authRepositoryProvider.overrideWithValue(auth),
            accountRepositoryProvider.overrideWithValue(account),
            safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
            checkinRepositoryProvider.overrideWithValue(
              FakeCheckinRepository(),
            ),
          ],
          child: const KemChoMetroApp(),
        ),
      );
      await tester.pumpAndSettle();
      return stored;
    }

    testWidgets('first launch explains the data, then is remembered', (
      tester,
    ) async {
      auth.setSignedIn(false);
      final prefs = await pumpApp(tester, prefs: {});
      expect(find.byType(ConsentScreen), findsOneWidget);
      for (final item in const [
        'Email',
        'Nickname and avatar',
        'Station check-ins and rides',
        'Chat',
        'Location',
      ]) {
        expect(find.text(item), findsOneWidget);
      }
      expect(
        find.textContaining('never store your coordinates'),
        findsOneWidget,
      );

      await tester.tap(find.text('I agree, continue'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(prefs.getInt(ConsentRepository.key), ConsentRepository.version);
      expect(ConsentRepository(prefs).load(), isTrue);
    });

    testWidgets('the notice is not shown again', (tester) async {
      auth.setSignedIn(false);
      await pumpApp(
        tester,
        prefs: {ConsentRepository.key: ConsentRepository.version},
      );
      expect(find.byType(ConsentScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('the notice fits 360x640 at 1.3x text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, prefs: {}, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      expect(find.text('I agree, continue'), findsOneWidget);
    });

    testWidgets('deleting from Settings ends on Login', (tester) async {
      await pumpApp(
        tester,
        prefs: {ConsentRepository.key: ConsentRepository.version},
      );
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete account'));
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
      await tester.pumpAndSettle();

      expect(account.deletes, 1);
      expect(auth.isSignedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.text('Your account was deleted.'), findsOneWidget);
    });
  });
}
