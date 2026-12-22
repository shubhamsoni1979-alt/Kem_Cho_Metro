import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/profile.dart';
import '../../features/auth/data/profile_repository.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/providers/profile_providers.dart';
import '../../features/auth/widgets/avatar_editor_sheet.dart';
import '../../features/checkin/data/checkin_repository.dart';
import '../../features/checkin/data/checkin_snapshot.dart';
import '../../features/checkin/providers/checkin_providers.dart';
import '../../features/dm/data/dm_repository.dart';
import '../../features/dm/providers/dm_providers.dart';
import '../../features/engagement/data/engagement.dart';
import '../../features/engagement/data/engagement_repository.dart';
import '../../features/engagement/providers/engagement_providers.dart';
import '../../features/friends/data/friend_entry.dart';
import '../../features/game/providers/game_providers.dart';
import '../../features/friends/data/friend_repository.dart';
import '../../features/friends/providers/friend_request_providers.dart';
import '../../features/home/data/map_presence.dart';
import '../../features/ride/data/chat_message.dart';
import '../../features/ride/data/chat_repository.dart';
import '../../features/ride/data/ride_repository.dart';
import '../../features/ride/data/ride_session.dart';
import '../../features/ride/providers/chat_providers.dart';
import '../../features/ride/providers/ride_providers.dart';
import '../../features/safety/data/report_reason.dart';
import '../../features/safety/data/safety_repository.dart';
import '../../features/safety/providers/safety_providers.dart';
import '../../features/home/providers/map_providers.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/settings/data/account_privacy.dart';
import '../../features/settings/data/account_repository.dart';
import '../../features/settings/providers/account_providers.dart';
import '../../features/settings/providers/theme_mode_provider.dart';
import '../../features/settings/screens/consent_screen.dart';
import '../../features/settings/widgets/theme_toggle_button.dart';
import '../models/avatar_config.dart';
import 'fake_game_server.dart';
import '../theme/app_spacing.dart';
import '../utils/app_failure.dart';
import '../utils/ist_date.dart';
import '../utils/uuid.dart';
import '../theme/app_theme.dart';
import '../widgets/app_avatar.dart';
import '../widgets/app_avatar_body.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_snack.dart';
import '../widgets/app_text_field.dart';
import '../widgets/avatar_ring.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

/// Debug-only app that shows every shared widget, to check spacing and sizes.
/// Started from main.dart with --dart-define=WIDGET_PREVIEW=true.
class WidgetPreviewApp extends ConsumerWidget {
  const WidgetPreviewApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Widget preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      home: const WidgetPreviewScreen(),
    );
  }
}

class WidgetPreviewScreen extends StatelessWidget {
  const WidgetPreviewScreen({super.key});

  static const List<Widget> _sections = [
    _Section(title: 'Screens', child: _ScreensDemo()),
    _Section(title: 'Buttons', child: _ButtonsDemo()),
    _Section(title: 'Avatars', child: _AvatarsDemo()),
    _Section(title: 'Full body', child: _BodiesDemo()),
    _Section(title: 'Avatar editor', child: _EditorDemo()),
    _Section(title: '50 avatars', child: _AvatarListDemo()),
    _Section(title: 'Text fields', child: _TextFieldsDemo()),
    _Section(title: 'Card', child: _CardDemo()),
    _Section(title: 'Snack', child: _SnackDemo()),
    _Section(
      title: 'Empty state',
      child: _DemoBox(
        child: EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'No riders yet',
          message: 'Check in at a station to meet people.',
        ),
      ),
    ),
    _Section(
      title: 'Loading',
      child: _DemoBox(child: LoadingView(message: 'Finding your train...')),
    ),
    _Section(
      title: 'Error',
      child: _DemoBox(child: ErrorView(onRetry: _noop)),
    ),
  ];

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Widget preview'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          itemCount: _sections.length,
          itemBuilder: (_, index) => _sections[index],
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xl),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    );
  }
}

/// Gives full-screen widgets (EmptyState, LoadingView, ErrorView) a fixed
/// height so they can sit inside the scrolling list.
class _DemoBox extends StatelessWidget {
  const _DemoBox({required this.child});

  static const double _height = AppSpacing.xxl * 10;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: AppCard(child: child),
    );
  }
}

class _ButtonsDemo extends StatelessWidget {
  const _ButtonsDemo();

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppButton(label: 'Check in', onPressed: _noop),
        AppButton(
          label: 'Add friend',
          icon: Icons.person_add_alt_1_rounded,
          onPressed: _noop,
        ),
        AppButton(
          label: 'Log out',
          variant: AppButtonVariant.outlined,
          onPressed: _noop,
        ),
        AppButton(label: 'Saving', isLoading: true, onPressed: _noop),
        AppButton(
          label: 'Saving',
          variant: AppButtonVariant.outlined,
          isLoading: true,
          onPressed: _noop,
        ),
        AppButton(label: 'Disabled', onPressed: null),
      ],
    );
  }
}

class _AvatarsDemo extends StatelessWidget {
  const _AvatarsDemo();

  static const int _seedCount = 12;
  static const AvatarConfig _sample = AvatarConfig(
    skin: 1,
    hairStyle: 2,
    hairColor: 1,
    outfit: 1,
    background: 2,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(
          spacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppAvatar(config: _sample, size: AppAvatarSize.small),
            AppAvatar(config: _sample),
            AppAvatar(config: _sample, size: AppAvatarSize.large),
            AvatarRing(
              child: AppAvatar(config: _sample, size: AppAvatarSize.large),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (var seed = 0; seed < _seedCount; seed++)
              AppAvatar.seed(
                seed: seed,
                size: AppAvatarSize.large,
                semanticLabel: 'Avatar $seed',
              ),
          ],
        ),
      ],
    );
  }
}

class _BodiesDemo extends StatelessWidget {
  const _BodiesDemo();

  static const double _height = AppSpacing.xxl * 4;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xl,
      runSpacing: AppSpacing.md,
      children: [
        for (final (pose, seed) in const [
          (AvatarPose.stand, 3),
          (AvatarPose.wave, 8),
          (AvatarPose.walk, 11),
        ])
          AppAvatarBody(
            config: AvatarConfig.fromSeed(seed),
            size: _height,
            pose: pose,
            semanticLabel: '${pose.name} pose',
          ),
      ],
    );
  }
}

/// 50 ringed avatars in a lazy list, to check scrolling stays smooth.
class _AvatarListDemo extends StatelessWidget {
  const _AvatarListDemo();

  static const int _count = 50;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height:
          AppSpacing.avatarLg + (AppSpacing.ringWidth + AppSpacing.ringGap) * 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _count,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, index) => AvatarRing(
          child: AppAvatar.seed(seed: index, size: AppAvatarSize.large),
        ),
      ),
    );
  }
}

class _EditorDemo extends StatefulWidget {
  const _EditorDemo();

  @override
  State<_EditorDemo> createState() => _EditorDemoState();
}

class _EditorDemoState extends State<_EditorDemo> {
  AvatarConfig _config = AvatarConfig.fromSeed(5);

  Future<void> _edit() async {
    final saved = await showAvatarEditor(context, initial: _config);
    if (saved == null || !mounted) return;
    setState(() => _config = saved);
    showAppSnack(context, 'Avatar saved');
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AvatarRing(
          child: AppAvatar(config: _config, size: AppAvatarSize.large),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: AppButton(
            label: 'Edit avatar',
            icon: Icons.edit_rounded,
            onPressed: _edit,
          ),
        ),
      ],
    );
  }
}

class _ScreensDemo extends StatelessWidget {
  const _ScreensDemo();

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    return Column(
      spacing: AppSpacing.md,
      children: [
        AppButton(
          label: 'Open Home screen',
          icon: Icons.home_rounded,
          onPressed: () => open(const HomeScreen()),
        ),
        AppButton(
          label: 'Open first-launch notice',
          icon: Icons.privacy_tip_rounded,
          variant: AppButtonVariant.outlined,
          onPressed: () => open(const ConsentScreen()),
        ),
      ],
    );
  }
}

/// Preview-only stand-in for Supabase Auth: always signed in.
class _PreviewAuthRepository implements AuthRepository {
  const _PreviewAuthRepository();

  @override
  bool get isSignedIn => true;

  @override
  Stream<bool> watchSignedIn() => Stream.value(true);

  @override
  Future<void> signIn({required String email, required String password}) =>
      Future<void>.value();

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String nickname,
    required int avatarSeed,
  }) => Future.value(SignUpOutcome.signedIn);

  @override
  Future<bool> isNicknameAvailable(String nickname) => Future.value(true);

  @override
  Future<void> signOut() => Future<void>.value();
}

/// Preview-only stand-in for Supabase: pretends to save after a short wait.
class _PreviewProfileRepository implements ProfileRepository {
  const _PreviewProfileRepository();

  static const Duration _fakeDelay = Duration(milliseconds: 700);

  @override
  Future<void> updateAvatar(AvatarConfig config) =>
      Future<void>.delayed(_fakeDelay);

  @override
  Future<void> updateName(String name) => Future<void>.delayed(_fakeDelay);

  @override
  Future<Profile> fetchMyProfile() async => Profile(
    id: 'preview',
    name: 'preview_rider',
    avatarSeed: 5,
    createdAt: DateTime(2026),
  );
}

/// Overrides main.dart applies when it opens the preview.
final List<Override> widgetPreviewOverrides = [
  authRepositoryProvider.overrideWithValue(const _PreviewAuthRepository()),
  profileRepositoryProvider.overrideWithValue(
    const _PreviewProfileRepository(),
  ),
  accountRepositoryProvider.overrideWith((ref) => _PreviewAccountRepository()),
  mapPresenceProvider.overrideWithValue(AsyncData(_previewPresence)),
  checkinRepositoryProvider.overrideWithValue(
    const _PreviewCheckinRepository(),
  ),
  friendRepositoryProvider.overrideWith((ref) => _PreviewFriendRepository()),
  dmRepositoryProvider.overrideWith((ref) => _PreviewDmRepository()),
  engagementRepositoryProvider.overrideWithValue(
    const _PreviewEngagementRepository(),
  ),
  // The opponent joins after a moment and plays the first empty square.
  gameRepositoryProvider.overrideWith(
    (ref) => FakeGameServer(
      me: 'preview',
      opponent: 'vivek',
      opponentName: 'vivek',
      opponentDelay: const Duration(milliseconds: 1500),
    ),
  ),
  rideRepositoryProvider.overrideWithValue(const _PreviewRideRepository()),
  chatRepositoryProvider.overrideWith((ref) => _PreviewChatRepository()),
  safetyRepositoryProvider.overrideWithValue(const _PreviewSafetyRepository()),
];

class _PreviewSafetyRepository implements SafetyRepository {
  const _PreviewSafetyRepository();

  @override
  Future<void> block(String userId) =>
      Future<void>.delayed(const Duration(milliseconds: 500));

  @override
  Future<Set<String>> fetchBlocked() async => const {};

  @override
  Future<void> report({
    required String targetUserId,
    String? messageId,
    required ReportReason reason,
  }) => Future<void>.delayed(const Duration(milliseconds: 500));
}

/// A room with a few messages. Sent messages appear after a short delay;
/// a message containing "fail" fails, to show Retry.
class _PreviewChatRepository implements ChatRepository {
  _PreviewChatRepository() {
    final start = DateTime.now().subtract(const Duration(minutes: 6));
    var minute = 0;
    ChatMessage sample(String id, String name, int seed, String body) =>
        ChatMessage(
          id: 'sample-${minute++}',
          userId: id,
          senderName: name,
          avatar: AvatarConfig.fromSeed(seed),
          body: body,
          createdAt: start.add(Duration(minutes: minute)),
        );
    _messages = [
      sample('a', 'asha', 1, 'Kem cho! Anyone going to Kalupur?'),
      sample('a', 'asha', 1, 'Train is packed today 😅'),
      sample('v', 'vivek', 2, 'Going till Gheekanta'),
      sample('preview', 'preview_rider', 5, 'Same, till Kalupur!'),
      sample('v', 'vivek', 2, 'AC is working at least'),
      ChatMessage(
        id: 'sample-sticker',
        userId: 'a',
        senderName: 'asha',
        avatar: AvatarConfig.fromSeed(1),
        body: '',
        kind: MessageKind.sticker,
        createdAt: start.add(const Duration(minutes: 5)),
      ),
      ChatMessage(
        id: 'sample-voice',
        userId: 'v',
        senderName: 'vivek',
        avatar: AvatarConfig.fromSeed(2),
        body: '',
        kind: MessageKind.voice,
        meta: const {
          'duration_ms': 14000,
          'bars': [0.2, 0.5, 0.9, 0.6, 0.3, 0.7, 1, 0.4, 0.6, 0.2],
        },
        createdAt: start.add(const Duration(minutes: 6)),
      ),
    ].reversed.toList();
  }

  late List<ChatMessage> _messages;
  final StreamController<List<ChatMessage>> _changes =
      StreamController<List<ChatMessage>>.broadcast();

  @override
  Stream<List<ChatMessage>> watchRoom() async* {
    yield _messages;
    yield* _changes.stream;
  }

  @override
  Future<void> send({
    required String id,
    required MessageKind kind,
    String body = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (body.contains('fail')) throw AppFailure.network;
    _messages = [
      ChatMessage(
        id: id,
        userId: 'preview',
        senderName: 'preview_rider',
        avatar: AvatarConfig.fromSeed(5),
        body: body,
        kind: kind,
        createdAt: DateTime.now(),
      ),
      ..._messages,
    ];
    _changes.add(_messages);
  }
}

/// Locked at first; "I'm on the metro" opens a 45-minute session.
class _PreviewRideRepository implements RideRepository {
  const _PreviewRideRepository();

  @override
  Future<RideSession?> fetchActive() async => null;

  @override
  Future<RideSession> startRide() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return RideSession(
      stationId: 1,
      expiresAt: DateTime.now().add(const Duration(minutes: 45)),
    );
  }
}

/// Pretends to save; the preview's map uses [_previewPresence].
class _PreviewCheckinRepository implements CheckinRepository {
  const _PreviewCheckinRepository();

  @override
  Future<CheckinSnapshot> fetch() async => CheckinSnapshot.empty;

  @override
  Future<void> checkIn(int stationId) =>
      Future<void>.delayed(const Duration(milliseconds: 700));
}

/// Keeps the switches in memory; deleting only pretends.
class _PreviewAccountRepository implements AccountRepository {
  static const Duration _delay = Duration(milliseconds: 700);
  AccountPrivacy _privacy = const AccountPrivacy();

  @override
  Future<AccountPrivacy> fetchPrivacy() async => _privacy;

  @override
  Future<void> savePrivacy(AccountPrivacy privacy) async {
    await Future<void>.delayed(_delay);
    _privacy = privacy;
  }

  @override
  Future<void> deleteAccount() => Future<void>.delayed(_delay);
}

/// A 3-day streak, five stamps and one quest done.
class _PreviewEngagementRepository implements EngagementRepository {
  const _PreviewEngagementRepository();

  @override
  Future<UserStats> fetchStats() async =>
      UserStats(streak: 3, lastRideDate: IstDate.of(DateTime.now()), rides: 9);

  @override
  Future<Map<int, DateTime>> fetchStamps() async {
    final now = DateTime.now();
    return {
      for (final (i, id) in const [1, 2, 6, 9, 14].indexed)
        id: now.subtract(Duration(days: 12 - i * 2)),
    };
  }

  @override
  Future<DailyQuests> fetchQuests() async => const DailyQuests(saidHi: true);
}

/// Two friends, one request each way. Accept, decline, cancel and
/// unfriend change the list after a short delay.
class _PreviewFriendRepository implements FriendRepository {
  _PreviewFriendRepository() {
    final now = DateTime.now();
    FriendEntry entry(
      String name,
      int seed, {
      bool accepted = true,
      bool incoming = false,
      int hoursAgo = 1,
    }) => FriendEntry(
      friendshipId: 'f-$name',
      rider: _previewRider(name, seed),
      accepted: accepted,
      incoming: incoming,
      createdAt: now.subtract(Duration(hours: hoursAgo)),
    );
    _entries = [
      entry('asha', 1, accepted: false, incoming: true),
      entry('vivek', 2, accepted: false, hoursAgo: 3),
      entry('mehul', 3, hoursAgo: 30),
      entry('kinjal', 7, hoursAgo: 50),
    ];
  }

  static const Duration _delay = Duration(milliseconds: 700);
  late List<FriendEntry> _entries;
  final StreamController<List<FriendEntry>> _changes =
      StreamController<List<FriendEntry>>.broadcast();

  @override
  Future<void> sendRequest(String userId) => Future<void>.delayed(_delay);

  @override
  Stream<List<FriendEntry>> watchFriends() async* {
    yield _entries;
    yield* _changes.stream;
  }

  @override
  Future<void> accept(String friendshipId) async {
    await Future<void>.delayed(_delay);
    _entries = [
      for (final e in _entries)
        if (e.friendshipId == friendshipId)
          FriendEntry(
            friendshipId: e.friendshipId,
            rider: e.rider,
            accepted: true,
            incoming: e.incoming,
            createdAt: e.createdAt,
          )
        else
          e,
    ];
    _changes.add(_entries);
  }

  @override
  Future<void> remove(String friendshipId) async {
    await Future<void>.delayed(_delay);
    _entries = [
      for (final e in _entries)
        if (e.friendshipId != friendshipId) e,
    ];
    _changes.add(_entries);
  }
}

/// 60 old messages (so older ones load on scroll up). The friend answers
/// each text a moment later; a message containing "fail" fails.
class _PreviewDmRepository implements DmRepository {
  _PreviewDmRepository() {
    final start = DateTime.now().subtract(const Duration(hours: 2));
    const lines = [
      'Kem cho! Same train tomorrow?',
      'Yes, the 8:40 from Thaltej',
      'Front coach is less crowded',
      'Noted 👍',
    ];
    _history = [
      for (var i = 0; i < 60; i++)
        ChatMessage(
          id: 'dm-$i',
          userId: i.isEven ? 'friend' : 'preview',
          senderName: '',
          avatar: AvatarConfig.fromSeed(0),
          body: '${lines[i % lines.length]} (#${i + 1})',
          createdAt: start.add(Duration(minutes: i)),
        ),
    ].reversed.toList();
  }

  late List<ChatMessage> _history;
  final StreamController<ChatMessage> _incoming =
      StreamController<ChatMessage>.broadcast();
  String _friendId = 'friend';

  @override
  Future<List<ChatMessage>> fetchPage(
    String friendId, {
    DateTime? before,
    int limit = DmRepository.pageSize,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _friendId = friendId;
    return [
      for (final m in _history)
        if (before == null || m.createdAt.isBefore(before))
          ChatMessage(
            id: m.id,
            userId: m.userId == 'friend' ? friendId : m.userId,
            senderName: '',
            avatar: m.avatar,
            body: m.body,
            createdAt: m.createdAt,
          ),
    ].take(limit).toList();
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
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (body.contains('fail')) throw AppFailure.network;
    if (kind != MessageKind.text) return;
    Timer(const Duration(milliseconds: 1500), () {
      _incoming.add(
        ChatMessage(
          id: uuidV4(),
          userId: _friendId,
          senderName: '',
          avatar: AvatarConfig.fromSeed(0),
          body: 'Haha, see you on the platform!',
          createdAt: DateTime.now(),
        ),
      );
    });
  }
}

MapRider _previewRider(String name, int seed) =>
    MapRider(id: name, name: name, avatar: AvatarConfig.fromSeed(seed));

/// Sample riders so the map's glows, friends and group can be seen.
final MapPresence _previewPresence = MapPresence(
  countsByStation: const {0: 4, 4: 2, 8: 1, 10: 6, 15: 4},
  me: _previewRider('preview_rider', 5),
  myStation: 0,
  ridersHere: [
    _previewRider('asha', 1),
    _previewRider('vivek', 2),
    MapRider(
      id: 'dev',
      name: 'dev',
      avatar: AvatarConfig.fromSeed(9),
      friendStatus: FriendStatus.friends,
    ),
  ],
  friends: [
    FriendOnMap(rider: _previewRider('mehul', 3), station: 8),
    FriendOnMap(rider: _previewRider('kinjal', 7), station: 15),
  ],
);

class _TextFieldsDemo extends StatelessWidget {
  const _TextFieldsDemo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppTextField(
          label: 'Nickname',
          hintText: '3-16 letters, numbers or _',
          maxLength: 16,
        ),
        AppTextField(label: 'Password', obscure: true),
        AppTextField(label: 'Email', errorText: 'Enter a valid email address.'),
      ],
    );
  }
}

class _CardDemo extends StatelessWidget {
  const _CardDemo();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          const AppAvatar.seed(seed: 3, size: AppAvatarSize.large),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gujarat University', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text('Next train in 4 min', style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SnackDemo extends StatelessWidget {
  const _SnackDemo();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        AppButton(
          label: 'Show snack',
          expand: false,
          onPressed: () => showAppSnack(context, 'Checked in at Thaltej'),
        ),
        AppButton(
          label: 'Show error',
          variant: AppButtonVariant.outlined,
          expand: false,
          onPressed: () =>
              showAppSnack(context, 'No internet. Try again.', isError: true),
        ),
      ],
    );
  }
}
