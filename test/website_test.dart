import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/core/config/links.dart';

import '../tool/build_site.dart';

void main() {
  final (files, _) = buildSite();

  test('the pages match their sources (dart run tool/build_site.dart)', () {
    files.forEach((path, html) {
      expect(File(path).readAsStringSync(), html, reason: path);
    });
  });

  test('every page the app links to exists', () {
    for (final uri in [Links.terms, Links.privacy, Links.rules]) {
      expect(files, contains('website${uri.path}/index.html'));
    }
  });

  test('links inside the site lead somewhere', () {
    final all = {
      ...files,
      'website/index.html': File('website/index.html').readAsStringSync(),
    };
    all.forEach((path, html) {
      for (final m in RegExp('(?:href|src)="([^":]+)"').allMatches(html)) {
        final target = Uri.file(path).resolve(m[1]!);
        final file = target.path.endsWith('/')
            ? '${target.path}index.html'
            : target.path;
        expect(File(file).existsSync(), isTrue, reason: '$path -> ${m[1]}');
        if (target.hasFragment) {
          expect(files[file], contains('id="${target.fragment}"'));
        }
      }
    });
  });
}
