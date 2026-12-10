import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';
import '../../auth/screens/profile_screen.dart';
import '../../settings/widgets/theme_toggle_button.dart';

/// Placeholder until the home module replaces it.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kem Cho Metro'),
        actions: [
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: const SafeArea(
        child: EmptyState(
          icon: Icons.directions_subway_rounded,
          title: "You're in!",
          message: 'Your ride feed will show up here.',
        ),
      ),
    );
  }
}
