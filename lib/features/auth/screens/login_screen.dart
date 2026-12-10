import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';

/// Placeholder until the auth module replaces it with the real sign-in flow.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: Icons.train_rounded,
          iconColor: AppColors.primary,
          title: 'Kem Cho Metro',
          message: 'Sign in is coming soon.',
        ),
      ),
    );
  }
}
