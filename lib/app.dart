import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/error_view.dart';
import 'core/widgets/loading_view.dart';
import 'features/auth/providers/auth_providers.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/settings/providers/consent_provider.dart';
import 'features/settings/providers/theme_mode_provider.dart';
import 'features/settings/screens/consent_screen.dart';

class KemChoMetroApp extends ConsumerWidget {
  const KemChoMetroApp({super.key});

  static final GlobalKey<NavigatorState> _navigatorKey =
      GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // When the user signs in or out (or the session expires), close any
    // pushed screens (sign-up, profile) so the auth gate is on top.
    ref.listen(isSignedInProvider.select((s) => s.value), (previous, next) {
      if (previous != null && previous != next) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Kem Cho Metro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      // The data notice comes first, once per phone.
      home: ref.watch(consentProvider)
          ? const AuthGate()
          : const ConsentScreen(),
    );
  }
}

/// Shows Login or Home based on the live auth state.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(isSignedInProvider);
    return signedIn.when(
      data: (isSignedIn) =>
          isSignedIn ? const HomeScreen() : const LoginScreen(),
      loading: () => const Scaffold(body: SafeArea(child: LoadingView())),
      error: (_, _) => Scaffold(
        body: SafeArea(
          child: ErrorView(
            message:
                "We couldn't check your sign-in. "
                'Check your connection and try again.',
            onRetry: () => ref.invalidate(isSignedInProvider),
          ),
        ),
      ),
    );
  }
}
