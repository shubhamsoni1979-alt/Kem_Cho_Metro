import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kem_cho_metro/features/home/data/timetable.dart';

/// Mistakes that would only show up after a release.
void main() {
  final stations = Timetable.fromMap(
    jsonDecode(File('assets/timetable.json').readAsStringSync())
        as Map<String, dynamic>,
  ).stations;

  test('every station has real coordinates in Ahmedabad', () {
    expect(stations, hasLength(18));
    for (final s in stations) {
      expect(s.lat, inInclusiveRange(22.95, 23.12), reason: s.name);
      expect(s.lng, inInclusiveRange(72.45, 72.72), reason: s.name);
    }
    // The line runs west to east.
    for (var i = 1; i < stations.length; i++) {
      expect(stations[i].lng, greaterThan(stations[i - 1].lng));
    }
  });

  test('the ride check uses the same coordinates as the app', () {
    final source = File(
      'supabase/functions/start-ride/index.ts',
    ).readAsStringSync();
    final server =
        RegExp(r'^  \[([\d.]+), ([\d.]+)\], // (\d+)', multiLine: true)
            .allMatches(source)
            .map(
              (m) =>
                  (int.parse(m[3]!), double.parse(m[1]!), double.parse(m[2]!)),
            )
            .toList();
    expect(server, [for (final s in stations) (s.id, s.lat, s.lng)]);
  });

  test('the manifest has what a release build needs', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
    expect(manifest, contains('android:screenOrientation="portrait"'));
    expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });
}
