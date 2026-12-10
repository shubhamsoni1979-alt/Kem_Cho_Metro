/// An error with a message that is safe to show to users. Repositories
/// turn raw exceptions into these, so screens never show exception text.
class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  static const AppFailure network = AppFailure(
    'No internet connection. Check it and try again.',
  );
  static const AppFailure unknown = AppFailure(
    'Something went wrong. Check your connection and try again.',
  );

  /// The message to show for any error: its own text if it is an
  /// [AppFailure], otherwise a generic one.
  static String messageOf(Object? error) =>
      error is AppFailure ? error.message : unknown.message;

  @override
  String toString() => 'AppFailure($message)';
}
