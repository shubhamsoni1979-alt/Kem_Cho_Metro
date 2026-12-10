import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'error_view.dart';

/// Stand-alone app shown when the app cannot start, for example when the
/// Supabase keys were not passed with --dart-define.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kem Cho Metro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: Scaffold(
        body: SafeArea(
          child: ErrorView(title: title, message: message),
        ),
      ),
    );
  }
}
