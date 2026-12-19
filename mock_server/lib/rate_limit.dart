/// Failed password attempts per key, in memory: a restart forgets them.
class RateLimit {
  RateLimit(this._now);

  static const maxFailures = 5;
  static const window = Duration(minutes: 15);

  final DateTime Function() _now;
  final _failures = <String, List<DateTime>>{};

  /// Seconds until the next attempt, or null when one is allowed now.
  int? retryAfter(String key) {
    final now = _now();
    final recent = _failures[key]
      ?..removeWhere((failure) => !now.isBefore(failure.add(window)));
    if (recent == null || recent.length < maxFailures) return null;
    final wait = recent.first.add(window).difference(now);
    return (wait.inMilliseconds / 1000).ceil();
  }

  void fail(String key) => (_failures[key] ??= []).add(_now());

  void reset(String key) => _failures.remove(key);
}
