import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/debug/widget_preview_screen.dart';
import 'core/widgets/error_view.dart';
import 'core/widgets/startup_error_app.dart';
import 'data/local_storage.dart';
import 'data/supabase_client.dart';

void main() {
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    _installErrorHandlers();

    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Object catch (error, stack) {
      _logError(error, stack);
      runApp(const StartupErrorApp(title: "Couldn't start", message: _restart));
      return;
    }
    final overrides = [sharedPreferencesProvider.overrideWithValue(prefs)];

    if (kDebugMode && Env.widgetPreview) {
      runApp(
        ProviderScope(
          overrides: [...overrides, ...widgetPreviewOverrides],
          child: const WidgetPreviewApp(),
        ),
      );
      return;
    }

    if (!Env.isConfigured) {
      runApp(
        const StartupErrorApp(
          title: 'Setup needed',
          message:
              'SUPABASE_URL or SUPABASE_ANON_KEY is missing. Run the app '
              'with --dart-define=SUPABASE_URL=... and '
              '--dart-define=SUPABASE_ANON_KEY=...',
        ),
      );
      return;
    }

    try {
      await initSupabase();
    } on Object catch (error, stack) {
      _logError(error, stack);
      runApp(const StartupErrorApp(title: "Couldn't start", message: _restart));
      return;
    }

    runApp(ProviderScope(overrides: overrides, child: const KemChoMetroApp()));
  }, _logError);
}

const String _restart = 'Please close the app and open it again.';

void _installErrorHandlers() {
  // Errors thrown while building, laying out or painting widgets.
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
    _logError(details.exception, details.stack);
  };

  // Uncaught async errors from the engine/platform side.
  PlatformDispatcher.instance.onError = (error, stack) {
    _logError(error, stack);
    return true;
  };

  // In release builds, replace the grey error box with a friendly message.
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const Material(child: ErrorView());
  }
}

/// Debug builds only: release builds log nothing.
void _logError(Object error, StackTrace? stack) {
  if (!kDebugMode) return;
  developer.log(
    'Unhandled error',
    name: 'kem_cho_metro',
    error: error,
    stackTrace: stack,
  );
}
