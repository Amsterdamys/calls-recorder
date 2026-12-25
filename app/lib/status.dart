import 'package:flutter/material.dart';

import 'api.dart';
import 'l10n/l.dart';
import 'look.dart';

/// What gets a stopped recorder going again, named after what the button does.
/// Null when there is nothing to offer but the details.
({String label, VoidCallback run})? recovery(Health h, L l, VoidCallback openSetup) {
  if (h.code == 'not_paired') return (label: h.settingUp ? l.actionSetUp : l.actionPairAgain, run: openSetup);
  if (h.code != 'helper_down') return null;
  return switch (h.kind) {
    'wifi' => (label: l.s2Button, run: () => Api.fix('wifi')),
    'debugging' => (label: l.actionDebugging, run: () => Api.fix('wirelessDebugging')),
    'trust' => (label: l.actionPairAgain, run: openSetup),
    _ => (label: l.actionOpenSetup, run: openSetup),
  };
}

/// The small status in the top bar: one icon that says whether calls are being recorded.
class StatusButton extends StatelessWidget {
  const StatusButton({super.key, required this.health, required this.onOpen});
  final Health health;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    final ok = Look.of(context).ok;
    final extras = health.missingExtras.length;
    final (IconData icon, Color color, String tip) = health.settingUp
        // Someone who has not done the setup yet is not looking at a failure.
        ? (Icons.checklist_rounded, scheme.onSurface, health.title)
        : switch (health.status) {
            StatusKind.ready => (Icons.verified_user_rounded, ok, extras > 0 ? l.tipReadyUnfinished : l.tipReady),
            // The scheme's own red, so that the dot is as clear in the dark theme as in the light one.
            StatusKind.recording => (Icons.fiber_manual_record_rounded, scheme.error, l.tipRecording),
            StatusKind.starting => (Icons.hourglass_top_rounded, scheme.onSurfaceVariant, l.tipStarting),
            StatusKind.off => (Icons.pause_circle_outline_rounded, scheme.onSurfaceVariant, l.tipOff),
            StatusKind.problem => (Icons.warning_amber_rounded, scheme.error, l.tipProblem),
          };
    // No pulse here: during a call the panel right below is the one moving thing.
    Widget child = Icon(icon, color: color);
    if (health.status == StatusKind.ready && extras > 0) child = Badge(label: Text('$extras'), child: child);
    return IconButton(tooltip: tip, icon: child, onPressed: onOpen);
  }
}

class StatusCard extends StatelessWidget {
  const StatusCard({
    super.key,
    required this.health,
    this.onOpen,
    required this.onConnect,
    required this.onChanged,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 12, 4),
  });
  final Health health;

  /// Opens the details. Null on the Status page itself, where the panel is the summary.
  final VoidCallback? onOpen;

  /// Opens the setup guide.
  final VoidCallback onConnect;
  final EdgeInsets padding;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    final look = Look.of(context);
    final h = health;
    // Three kinds of panel and no others: green when calls are recorded, red when they are
    // not, and neutral for everything that is neither good nor bad news.
    final good = (bg: look.ok, fg: look.on);
    final bad = (bg: scheme.error, fg: scheme.onError);
    final plain = (bg: scheme.surfaceContainerHigh, fg: scheme.onSurface);
    late ({Color bg, Color fg}) kind;
    late IconData icon;
    late String title, detail;
    String time = '';
    ({String label, VoidCallback? run})? action;
    bool pulse = false;

    if (h.settingUp && h.enabled) {
      // The first launch: an invitation. Red is kept for real trouble.
      kind = plain;
      icon = Icons.checklist_rounded;
      title = l.cardSetupTitle;
      detail = h.detail;
      action = (label: l.actionSetUp, run: onConnect);
    } else if (!h.enabled) {
      kind = plain;
      icon = Icons.pause_rounded;
      title = l.tipOff;
      detail = l.cardOffDetail;
      action = (
        label: l.turnOn,
        run: () async {
          await Api.setPref('enabled', true);
          await onChanged();
        },
      );
    } else if (h.inCall && h.recordingHealthy) {
      kind = good;
      icon = Icons.fiber_manual_record_rounded;
      pulse = true;
      title = l.cardRecording;
      time = clock(h.recorded);
      detail = h.session['bothSides'] == true ? l.cardBothSides : l.cardAudioArriving;
    } else if (h.recordingStarting) {
      kind = plain;
      icon = Icons.fiber_manual_record_rounded;
      title = l.cardStartingTitle;
      detail = l.cardStartingDetail;
    } else if (h.inCall) {
      kind = bad;
      icon = Icons.priority_high_rounded;
      title = l.cardCallNotRecorded;
      detail = h.armed ? l.cardNoAudio : '${h.title}. ${h.detail}';
    } else if (h.armed) {
      kind = good;
      icon = Icons.check_rounded;
      title = l.tipReady;
      detail = l.cardReadyDetail;
    } else if (h.code == 'starting' || h.code == 'checking') {
      kind = plain;
      icon = Icons.hourglass_top_rounded;
      title = h.title;
      detail = h.detail;
    } else {
      kind = bad;
      icon = Icons.priority_high_rounded;
      title = l.tipProblem;
      detail = '${h.title}. ${h.detail}';
      final fix = recovery(h, l, onConnect);
      // Without a direct fix the details are the next step; on the Status page they are right below.
      if (fix != null || onOpen != null) action = (label: fix?.label ?? l.actionDetails, run: fix?.run ?? onOpen);
    }

    final bg = kind.bg, fg = kind.fg;
    final extras = h.missingExtras.length;
    // The mark is the panel turned inside out: a disc in the text colour, the sign in the panel's.
    // During a recording the sign is the red dot every recorder shows.
    // Only the dot pulses: a disc that fades with it would look switched off half the time.
    final sign = Icon(icon, size: pulse ? 20 : 26);
    final mark = Mark(
      size: 44,
      color: fg,
      on: pulse ? scheme.error : bg,
      child: pulse ? _Pulse(child: sign) : sign,
    );
    return Padding(
      padding: padding,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(panelRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 14, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    mark,
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A screen reader says the new state when it changes. Not during a
                          // recording: there the title is a clock that changes every second.
                          Semantics(
                            liveRegion: !pulse,
                            // Where the clock does not fit beside the words it goes under them, whole.
                            child: Wrap(
                              spacing: 10,
                              children: [
                                for (final part in [title, if (time.isNotEmpty) time])
                                  Text(
                                    part,
                                    style: tt.headlineSmall?.copyWith(color: fg, fontFeatures: const [FontFeature.tabularFigures()]),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(detail, style: tt.bodyMedium?.copyWith(color: fg)),
                        ],
                      ),
                    ),
                    if (onOpen != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Icon(Icons.chevron_right_rounded, color: fg),
                      ),
                  ],
                ),
                if (action != null) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(left: 60),
                    // The button is the panel's colours the other way round.
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: fg, foregroundColor: bg),
                      onPressed: action.run,
                      child: Text(action.label),
                    ),
                  ),
                ],
                if (extras > 0 && h.armed && !h.inCall) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(left: 60),
                    child: Text(l.permsLeft(extras), style: tt.titleSmall?.copyWith(color: fg)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  /// "Remove animations" in the phone's accessibility settings: the dot stands still, and
  /// nothing asks for a new picture sixty times a second.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      c.value = 0;
    } else if (!c.isAnimating) {
      c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: Tween(begin: 1.0, end: 0.35).animate(c), child: widget.child);
  }
}
