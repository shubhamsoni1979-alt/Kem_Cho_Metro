import 'dart:convert';

import 'package:flutter/services.dart';

import 'timetable.dart';

/// Loads assets/timetable.json once and keeps it in memory.
class TimetableRepository {
  TimetableRepository(this._bundle);

  final AssetBundle _bundle;
  Future<Timetable>? _cached;

  static const String assetPath = 'assets/timetable.json';

  Future<Timetable> load() => _cached ??= _read();

  Future<Timetable> _read() async {
    try {
      final text = await _bundle.loadString(assetPath);
      return Timetable.fromMap(jsonDecode(text) as Map<String, dynamic>);
    } on Object {
      _cached = null; // Allow Retry to read the file again.
      rethrow;
    }
  }
}
