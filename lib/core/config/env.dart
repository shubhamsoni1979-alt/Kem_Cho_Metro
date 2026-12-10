/// Compile-time configuration passed with --dart-define.
///
/// Only the Supabase anon key belongs here. Never put a service-role key in
/// the app.
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Debug only: opens the shared-widget preview instead of the app.
  static const bool widgetPreview = bool.fromEnvironment('WIDGET_PREVIEW');

  /// True when both values are present and the URL looks like a Supabase URL.
  static bool get isConfigured {
    final uri = Uri.tryParse(supabaseUrl);
    final validUrl =
        uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    return validUrl && supabaseAnonKey.isNotEmpty;
  }
}
