import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/friend_providers.dart';
import '../screens/friends_screen.dart';

/// The number of friend requests waiting for me, as a small orange badge.
/// Hidden when there are none.
class RequestsBadge extends ConsumerWidget {
  /// The badge on [child].
  const RequestsBadge({super.key, required Widget this.child});

  /// Just the badge, e.g. next to a tab title.
  const RequestsBadge.label({super.key}) : child = null;

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(incomingRequestCountProvider);
    final colors = context.colors;
    final child = this.child;
    if (child == null && count == 0) return const SizedBox.shrink();
    return Badge(
      label: Text(count > 99 ? '99+' : '$count'),
      isLabelVisible: count > 0,
      backgroundColor: colors.orange,
      textColor: colors.onOrange,
      child: child,
    );
  }
}

/// App bar button to the Friends screen, with the requests badge.
class FriendsButton extends ConsumerWidget {
  const FriendsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(incomingRequestCountProvider);
    return IconButton(
      tooltip: switch (count) {
        0 => 'Friends',
        1 => 'Friends, 1 new request',
        _ => 'Friends, $count new requests',
      },
      icon: const RequestsBadge(child: Icon(Icons.people_alt_rounded)),
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const FriendsScreen())),
    );
  }
}
