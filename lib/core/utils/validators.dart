/// Input rules shared by the app. The database enforces the same limits.
/// Each check returns a friendly error, or null when the value is fine.
abstract final class Validators {
  static const int emailMaxLength = 254;
  static const int passwordMinLength = 8;

  /// Supabase Auth ignores characters after 72 bytes, so cap it there.
  static const int passwordMaxLength = 72;
  static const int nicknameMinLength = 3;
  static const int nicknameMaxLength = 16;

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _nickname = RegExp(r'^[A-Za-z0-9_]{3,16}$');

  static String? email(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'Enter your email.';
    if (text.length > emailMaxLength || !_email.hasMatch(text)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String value) {
    if (value.length < passwordMinLength) {
      return 'Use at least $passwordMinLength characters.';
    }
    if (value.length > passwordMaxLength) {
      return 'Use at most $passwordMaxLength characters.';
    }
    return null;
  }

  static String? nickname(String value) {
    final text = value.trim();
    if (text.length < nicknameMinLength || text.length > nicknameMaxLength) {
      return 'Use $nicknameMinLength-$nicknameMaxLength characters.';
    }
    if (!_nickname.hasMatch(text)) {
      return 'Use only letters, numbers and _.';
    }
    return null;
  }
}
