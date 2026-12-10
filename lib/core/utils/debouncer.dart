import 'dart:async';

import 'package:flutter/foundation.dart';

/// Runs an action only after calls stop for [delay], e.g. to check a
/// nickname once the user pauses typing instead of on every key.
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 400)});

  final Duration delay;
  Timer? _timer;

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() => _timer?.cancel();
}
