/// The position of the player as it is drawn.
///
/// When play is pressed the player says "playing" at once and counts the time by itself, but
/// the sound begins a moment later (0.1 to 0.2 seconds were measured). Then it learns where the
/// sound really is and goes back there. Drawn as it comes, the bar runs ahead, jumps back
/// and only then moves evenly. So the bar waits for the sound to start, and a correction this
/// small never takes it back: it stands still until the sound has caught up.
class SteadyPosition {
  static const _wait = Duration(milliseconds: 600);

  /// A longer way back is a real one: the user moved to an earlier place.
  static const _correction = Duration(milliseconds: 500);

  Duration? _shown;
  Duration? _from;
  DateTime? _since;

  /// Play was pressed with the player standing at [at].
  void started(Duration at, DateTime now) {
    _from = at;
    _since = now;
  }

  /// What to draw when the player counts [raw] and last heard [reported] from the sound itself.
  Duration next(Duration raw, Duration reported, DateTime now) {
    final from = _from;
    if (from != null) {
      if (reported == from && now.difference(_since!) < _wait) return _shown = from;
      _from = null;
    }
    final shown = _shown;
    if (shown != null && raw < shown && shown - raw < _correction) return shown;
    return _shown = raw;
  }
}
