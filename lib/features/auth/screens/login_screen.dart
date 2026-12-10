import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';
import '../../settings/widgets/theme_toggle_button.dart';

/// Placeholder until the auth module replaces it with the real sign-in flow.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: const [ThemeToggleButton()]),
      body: const SafeArea(
        child: EmptyState(
          icon: Icons.train_rounded,
          title: 'Kem Cho Metro',
          message: 'Sign in is coming soon.',
        ),
      ),
    );
  }
}
