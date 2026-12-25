import 'package:callrec/steady.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Duration ms(int n) => Duration(milliseconds: n);
  final t0 = DateTime(2026);

  /// Feeds (time, counted, reported) and returns what was drawn.
  List<int> run(SteadyPosition s, List<(int, int, int)> steps) => [
    for (final (t, raw, reported) in steps) s.next(ms(raw), ms(reported), t0.add(ms(t))).inMilliseconds,
  ];

  test('the bar does not run ahead and jump back at the start', () {
    // The numbers measured on the emulator: counted up to 119, then back to 11.
    final drawn = run(SteadyPosition()..started(Duration.zero, t0), [(0, 0, 0), (60, 60, 0), (119, 119, 0), (134, 11, 10), (250, 127, 10), (400, 277, 10)]);
    expect(drawn, [0, 0, 0, 11, 127, 277]);
  });

  test('a second small correction makes it stand, not go back', () {
    final drawn = run(SteadyPosition()..started(Duration.zero, t0), [(100, 100, 0), (130, 140, 10), (200, 67, 64), (260, 127, 64), (300, 167, 64)]);
    expect(drawn, [0, 140, 140, 140, 167]);
  });

  test('moving to an earlier or a later place is drawn at once', () {
    expect(run(SteadyPosition(), [(0, 30000, 30000), (10, 20000, 20000), (20, 50000, 50000)]), [30000, 20000, 50000]);
  });

  test('going on from the middle waits there, and never for long', () {
    final s = SteadyPosition()..started(ms(5000), t0);
    expect(run(s, [(100, 5100, 5000), (599, 5599, 5000), (601, 5601, 5000)]), [5000, 5000, 5601]);
  });
}
