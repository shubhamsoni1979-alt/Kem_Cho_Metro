/// Spaces sends at least a gap apart (client-side debounce). The server
/// enforces the same gap; this avoids sending what it would refuse.
class SendSpacer {
  DateTime? _last;

  /// How long to wait before sending at [now], given the [gap].
  Duration waitFor(DateTime now, Duration gap) {
    final last = _last;
    final earliest = last == null ? now : last.add(gap);
    final at = earliest.isAfter(now) ? earliest : now;
    _last = at;
    return at.difference(now);
  }
}
