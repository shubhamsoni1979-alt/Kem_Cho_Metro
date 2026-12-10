import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/models/avatar_config.dart';
import 'package:kem_cho_metro/core/theme/app_theme.dart';
import 'package:kem_cho_metro/core/utils/app_failure.dart';
import 'package:kem_cho_metro/core/widgets/app_avatar.dart';
import 'package:kem_cho_metro/core/widgets/app_avatar_body.dart';
import 'package:kem_cho_metro/core/widgets/avatar_ring.dart';
import 'package:kem_cho_metro/features/auth/data/profile.dart';
import 'package:kem_cho_metro/features/auth/data/profile_repository.dart';
import 'package:kem_cho_metro/features/auth/providers/profile_providers.dart';
import 'package:kem_cho_metro/features/auth/widgets/avatar_editor_sheet.dart';
import 'package:material_ui/material_ui.dart';

class _FakeRepo implements ProfileRepository {
  _FakeRepo({this.fail = false});

  final bool fail;
  AvatarConfig? saved;

  @override
  Future<Profile> fetchMyProfile() async =>
      const Profile(id: 'me', name: 'rider', avatarSeed: 0);

  @override
  Future<void> updateName(String name) async {}

  @override
  Future<void> updateAvatar(AvatarConfig config) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (fail) throw Exception('offline');
    saved = config;
  }
}

Widget _app(Widget home, ProfileRepository repo) => ProviderScope(
  overrides: [profileRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(theme: AppTheme.light, home: home),
);

void main() {
  group('AvatarConfig', () {
    test('toMap and fromMap round-trip, with equality', () {
      const config = AvatarConfig(
        skin: 3,
        hairStyle: 2,
        hairColor: 1,
        outfit: 4,
        mood: 2,
        background: 4,
      );
      expect(AvatarConfig.fromMap(config.toMap()), config);
      expect(config.toMap()['hair_style'], 2);
    });

    test('bad stored values fall back to safe defaults', () {
      final config = AvatarConfig.fromMap(const {'skin': 99, 'mood': 'x'});
      expect(config, const AvatarConfig());
    });

    test('profile uses avatar, else falls back to avatar_seed', () {
      const config = AvatarConfig(outfit: 3);
      expect(AvatarConfig.fromProfile({'avatar': config.toMap()}), config);
      expect(
        AvatarConfig.fromProfile(const {'avatar': null, 'avatar_seed': 9}),
        AvatarConfig.fromSeed(9),
      );
    });

    test('same seed gives the same look, different seeds vary', () {
      expect(AvatarConfig.fromSeed(42), AvatarConfig.fromSeed(42));
      final looks = {for (var s = 0; s < 12; s++) AvatarConfig.fromSeed(s)};
      expect(looks.length, greaterThan(9));
    });
  });

  testWidgets('50 ringed avatars and every body pose render', (tester) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: ListView.builder(
            itemCount: 50,
            itemBuilder: (_, i) => Row(
              children: [
                AvatarRing(child: AppAvatar.seed(seed: i)),
                for (final pose in AvatarPose.values)
                  AppAvatarBody(
                    config: AvatarConfig.fromSeed(i),
                    size: 70,
                    pose: pose,
                  ),
              ],
            ),
          ),
        ),
        _FakeRepo(),
      ),
    );
    await tester.fling(find.byType(ListView), const Offset(0, -2000), 3000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Editor updates live and saves the chosen look', (tester) async {
    // A tall phone screen so every option row is visible.
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeRepo();
    AvatarConfig? result;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await showAvatarEditor(
                context,
                initial: const AvatarConfig(),
              ),
              child: const Text('open'),
            ),
          ),
        ),
        repo,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Mood 3'));
    await tester.pump();
    final preview = tester.widget<AppAvatarBody>(find.byType(AppAvatarBody));
    expect(preview.config.mood, 2);

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(repo.saved?.mood, 2);
    expect(result?.mood, 2);
  });

  testWidgets('Editor shows a friendly error when saving fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(body: AvatarEditorSheet(initial: AvatarConfig())),
        _FakeRepo(fail: true),
      ),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text(AppFailure.unknown.message), findsOneWidget);
    expect(find.textContaining('offline'), findsNothing);
  });
}
