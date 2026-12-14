import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/providers/profile_providers.dart';

/// "Kem cho, NAME!" heading at the top of Home.
class GreetingCard extends ConsumerWidget {
  const GreetingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(myProfileProvider.select((p) => p.value?.name));
    return Text(
      name == null ? 'Kem cho!' : 'Kem cho, $name!',
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }
}
