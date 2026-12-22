// Builds the public pages in website/ from docs/release.
//
//   dart run tool/build_site.dart
import 'dart:convert';
import 'dart:io';

/// Page folder -> (link text, source file in docs/release).
const Map<String, (String, String)> pages = {
  'terms': ('Terms', 'terms.md'),
  'privacy': ('Privacy', 'privacy-policy.md'),
  'rules': ('Community rules', 'community-rules.md'),
};

final RegExp _blank = RegExp(r'\[([A-Z][A-Z ]+)\]');

void main() {
  final (files, missing) = buildSite();
  files.forEach((path, html) {
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(html);
    stdout.writeln('Wrote $path');
  });
  if (missing.isEmpty) {
    stdout.writeln('Ready to publish.');
  } else {
    stdout.writeln(
      'DRAFT: fill these in docs/release/site-details.json, then build '
      'again:\n  ${missing.join('\n  ')}',
    );
  }
}

/// Returns each output file's HTML, and the details still blank.
(Map<String, String>, Set<String>) buildSite() {
  final details =
      (jsonDecode(File('docs/release/site-details.json').readAsStringSync())
              as Map<String, dynamic>)
          .cast<String, String>();
  final missing = <String>{};

  String fill(String text) => text.replaceAllMapped(_blank, (m) {
    final value = details[m[1]]?.trim() ?? '';
    if (value.isNotEmpty) return value;
    missing.add(m[1]!);
    return m[0]!;
  });

  final sources = {
    for (final MapEntry(:key, :value) in pages.entries)
      key: fill(File('docs/release/${value.$2}').readAsStringSync()),
  };
  final draft = missing.isNotEmpty;
  return (
    {
      'website/index.html': _page(null, _home, draft: draft),
      for (final MapEntry(:key, :value) in sources.entries)
        'website/$key/index.html': _page(key, value, draft: draft),
    },
    missing,
  );
}

const String _home = '''
# Kem Cho Metro

A friendly app for people who ride the Ahmedabad Metro. For adults aged 18 and over.

- [Terms of Use](terms.md)
- [Privacy Policy](privacy-policy.md)
- [Community Rules](community-rules.md)
- [Delete your account](privacy-policy.md#delete-your-account)
''';

String _page(String? current, String markdown, {required bool draft}) {
  final root = current == null ? './' : '../';
  final title = markdown.split('\n').first.substring(2);
  final nav = [
    for (final MapEntry(:key, :value) in pages.entries)
      '<a href="$root$key/"${key == current ? ' aria-current="page"' : ''}>'
          '${value.$1}</a>',
  ].join('\n      ');
  final notice = draft
      ? '    <p class="draft"><strong>Draft.</strong> This page is not final.'
            '</p>\n'
      : '';
  return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
${draft ? '  <meta name="robots" content="noindex">\n' : ''}  <title>${_escape(title)}</title>
  <link rel="icon" href="${root}icon.svg" type="image/svg+xml">
  <link rel="stylesheet" href="${root}style.css">
</head>
<body>
  <header>
    <a class="brand" href="$root"><img src="${root}icon.svg" alt="" width="36" height="36">Kem Cho Metro</a>
    <nav aria-label="Pages">
      $nav
    </nav>
  </header>
  <main>
$notice${_toHtml(markdown, root)}  </main>
  <footer>Not affiliated with Gujarat Metro Rail Corporation (GMRC) Limited.</footer>
</body>
</html>
''';
}

/// The small part of Markdown these pages use: headings, bullets,
/// paragraphs, bold and links.
String _toHtml(String markdown, String root) {
  final out = StringBuffer();
  for (final block in markdown.trim().split(RegExp(r'\n\s*\n'))) {
    if (block.startsWith('## ')) {
      final text = block.substring(3);
      final id = text
          .toLowerCase()
          .replaceAll(RegExp('[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-|-$'), '');
      out.writeln('    <h2 id="$id">${_inline(text, root)}</h2>');
    } else if (block.startsWith('# ')) {
      out.writeln('    <h1>${_inline(block.substring(2), root)}</h1>');
    } else if (block.startsWith('- ')) {
      out.writeln('    <ul>');
      for (final line in block.split('\n')) {
        out.writeln('      <li>${_inline(line.substring(2), root)}</li>');
      }
      out.writeln('    </ul>');
    } else {
      out.writeln('    <p>${_inline(block, root)}</p>');
    }
  }
  return out.toString();
}

String _inline(String text, String root) => _escape(text)
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\(([^)#]+)(#[^)]*)?\)'), (m) {
      final page = pages.entries.firstWhere((p) => p.value.$2 == m[2]).key;
      return '<a href="$root$page/${m[3] ?? ''}">${m[1]}</a>';
    })
    .replaceAllMapped(
      RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+'),
      (m) => '<a href="mailto:${m[0]}">${m[0]}</a>',
    )
    .replaceAllMapped(
      RegExp(r'\*\*(.+?)\*\*'),
      (m) => '<strong>${m[1]}</strong>',
    )
    .replaceAllMapped(_blank, (m) => '<mark>${m[0]}</mark>');

String _escape(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
