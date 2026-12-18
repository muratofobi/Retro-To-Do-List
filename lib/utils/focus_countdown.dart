/// The UI may stop receiving ticks while the app is suspended.
class FocusCountdown {
  DateTime? _deadline;
  Duration _remaining;

  FocusCountdown(this._remaining);

  bool get running => _deadline != null;
  int get seconds => (_remaining.inMicroseconds + 999999) ~/ 1000000;

  void start(DateTime now) {
    if (!running && _remaining > Duration.zero) {
      _deadline = now.add(_remaining);
    }
  }

  /// Returns true exactly once when the active session ends.
  bool refresh(DateTime now) {
    final deadline = _deadline;
    if (deadline == null) return false;
    final left = deadline.difference(now);
    if (left <= Duration.zero) {
      reset(Duration.zero);
      return true;
    }
    if (left < _remaining) _remaining = left;
    return false;
  }

  bool pause(DateTime now) {
    final completed = refresh(now);
    _deadline = null;
    return completed;
  }

  void reset(Duration duration) {
    _deadline = null;
    _remaining = duration;
  }
}
