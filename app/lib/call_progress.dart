import 'package:flutter/material.dart';

import 'api.dart';
import 'l10n/l.dart';
import 'look.dart';

/// What the phone is doing with one call, from the moment it is saved until its text is ready.
class RowBusy {
  const RowBusy(this.words, this.part, {this.step = 0, this.notes = false});
  final String words;

  /// How far this step is; null while no share is known.
  final double? part;

  /// 1 or 2 when notes follow the transcript, 0 when there is only one thing to do.
  final int step;

  /// The notes are being written, no longer the transcript.
  final bool notes;

  String label(L l) => step == 0 ? words : l.busyStep(step, words);
}

/// One piece of work with two steps: first the transcript, then the notes.
RowBusy? rowBusy(Health h, String key, L l) {
  final two = h.notesOn && h.notesReady && h.notes['unsupported'] != true;
  if (h.textCurrent == key) return RowBusy(l.textWorking(h.textPercent), h.textPercent == 0 ? null : h.textPercent / 100, step: two ? 1 : 0);
  if (h.textQueue.contains(key)) {
    // The first look at the queue comes a moment after the call was saved: that moment is already the first step.
    final idle = h.textCurrent.isEmpty;
    return RowBusy(idle ? l.textWorking(0) : l.textQueued, idle ? null : 0, step: two ? 1 : 0);
  }
  if (h.notesCurrent == key) return RowBusy(l.notesWorking, null, step: two ? 2 : 0, notes: true);
  if (h.notesQueue.contains(key)) {
    // Between the two steps, while the speech model makes room for the language model, nothing stands still.
    final idle = h.textCurrent.isEmpty && h.notesCurrent.isEmpty;
    return RowBusy(idle ? l.notesWorking : l.textQueued, idle ? null : 0, step: two ? 2 : 0, notes: true);
  }
  return null;
}

/// The bar of [busy]: with two steps it has two parts, and the first stays full during the second.
class CallProgress extends StatelessWidget {
  const CallProgress(this.busy, {super.key, required this.color});
  final RowBusy busy;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (busy.step == 0) return ThinProgress(value: busy.part, color: color);
    return Row(
      children: [
        Expanded(
          child: ThinProgress(value: busy.step == 1 ? busy.part : 1, color: color),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: ThinProgress(value: busy.step == 1 ? 0 : busy.part, color: color),
        ),
      ],
    );
  }
}
