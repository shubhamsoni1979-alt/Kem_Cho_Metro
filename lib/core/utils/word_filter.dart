/// Blocks offensive words in English, Hindi, Gujarati and Hinglish.
///
/// The app checks messages here for instant feedback; the database checks
/// again (`has_blocked_words` in the M7 migration) and that is what really
/// enforces it. Keep [_words] and [_allowed] in step with the
/// `blocked_words` and `allowed_words` tables.
abstract final class WordFilter {
  /// Lowercase, as people type them. Add or remove words here.
  static const List<String> _words = [
    // English
    'fuck', 'fucker', 'fucking', 'fucked', 'motherfucker', 'shit', 'shitty',
    'bullshit', 'bitch', 'bitches', 'bastard', 'asshole', 'dickhead', 'cunt',
    'whore', 'slut', 'nigger', 'nigga', 'faggot', 'fag', 'retard', 'pussy',
    'cock', 'wanker', 'twat',
    // Hinglish / Hindi (Latin)
    'chutiya', 'chutia', 'chootiya', 'madarchod', 'madarchodd', 'maderchod',
    'behenchod', 'bhenchod', 'benchod', 'bahenchod', 'bhosdike', 'bhosdi',
    'bhosda', 'gandu', 'gaandu', 'randi', 'harami', 'haramkhor', 'lund',
    'lauda', 'loda', 'lodu', 'chodu', 'bsdk', 'mc', 'bc', 'kutti', 'tatte',
    'jhaant',
    // Hindi (Devanagari)
    'चूतिया', 'चुतिया', 'मादरचोद', 'बहनचोद', 'भोसड़ी', 'भोसडी', 'गांडू',
    'रंडी', 'हरामी', 'लौड़ा', 'लोडा', 'कुत्ती', 'कमीना',
    // Gujarati
    'ચૂતિયા', 'ચુતિયા', 'માદરચોદ', 'બહેનચોદ', 'ભોસડી', 'ભોસડીના', 'રંડી',
    'હરામી', 'લોડુ', 'લવડા', 'ચોદુ', 'હરામખોર',
  ];

  /// Harmless words that collapse to a blocked one (see [containsBlocked]).
  static const Set<String> _allowed = {'niger'};

  static const String _leetFrom = '013457@\$!';
  static const String _leetTo = 'oieastasi';

  static final RegExp _split = RegExp(r'[^\p{L}\p{N}ऀ-ॿ઀-૿]+', unicode: true);
  static final RegExp _repeats = RegExp(r'(.)\1+', unicode: true);

  static final Set<String> _exact = {for (final w in _words) leet(w)};
  static final Set<String> _collapsed = {
    for (final w in _words)
      if (!_allowed.contains(collapse(leet(w)))) collapse(leet(w)),
  };
  static final List<String> _long = [
    for (final w in _words)
      if (collapse(leet(w)).length >= 6) collapse(leet(w)),
  ];

  /// Lowercase and undo leetspeak ("5h1t" -> "shit").
  static String leet(String text) {
    final buffer = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      final i = _leetFrom.indexOf(char);
      buffer.write(i < 0 ? char : _leetTo[i]);
    }
    return buffer.toString();
  }

  /// Collapses repeated letters ("fuuuck" -> "fuck").
  static String collapse(String text) =>
      text.replaceAllMapped(_repeats, (m) => m[1]!);

  /// True if [text] contains a blocked word. Same rules as the database:
  /// split into words, join runs of single letters ("f u c k"), match
  /// a word as spelled or after collapsing repeats, and match long words
  /// (6+ letters) inside other text.
  static bool containsBlocked(String text) {
    final tokens = <String>[];
    final buffer = StringBuffer();
    void flush() {
      if (buffer.length > 1) tokens.add(buffer.toString());
      buffer.clear();
    }

    for (final part in leet(text).split(_split)) {
      if (part.length == 1) {
        buffer.write(part);
      } else {
        flush();
        if (part.length > 1) tokens.add(part);
      }
    }
    flush();

    for (final token in tokens) {
      if (_exact.contains(token) || _collapsed.contains(collapse(token))) {
        return true;
      }
    }
    final squashed = collapse(tokens.join());
    return _long.any(squashed.contains);
  }

  static final RegExp _link = RegExp(
    r'(https?://|www\.|[a-z0-9-]+\.(com|in|net|org|io|me|co|app|xyz|link|ly|gg|tk)\b)',
    caseSensitive: false,
  );

  /// True if [text] looks like it has a link. New accounts can't send links.
  static bool containsLink(String text) => _link.hasMatch(text);
}
