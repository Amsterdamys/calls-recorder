import 'package:flutter/material.dart';

import 'api.dart';
import 'l10n/l.dart';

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
    final extras = health.missingExtras.length;
    final (IconData icon, Color color, String tip) = health.settingUp
        // Someone who has not done the setup yet is not looking at a failure.
        ? (Icons.checklist_rounded, scheme.primary, health.title)
        : switch (health.status) {
            StatusKind.ready => (Icons.verified_user_rounded, scheme.primary, extras > 0 ? l.tipReadyUnfinished : l.tipReady),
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
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
    final h = health;
    late Color bg, fg;
    late IconData icon;
    late String title, detail;
    Widget? action;
    bool pulse = false;

    if (h.settingUp && h.enabled) {
      // The first launch: an invitation, in the app's own colour. Red is kept for real trouble.
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.checklist_rounded;
      title = l.cardSetupTitle;
      detail = h.detail;
      action = FilledButton(onPressed: onConnect, child: Text(l.actionSetUp));
    } else if (!h.enabled) {
      bg = scheme.surfaceContainerHigh;
      fg = scheme.onSurface;
      icon = Icons.pause_circle_outline_rounded;
      title = l.tipOff;
      detail = l.cardOffDetail;
      action = FilledButton(
        onPressed: () async {
          await Api.setPref('enabled', true);
          await onChanged();
        },
        child: Text(l.turnOn),
      );
    } else if (h.inCall && h.recordingHealthy) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.fiber_manual_record_rounded;
      pulse = true;
      title = l.cardRecording(clock(h.recorded));
      detail = h.session['bothSides'] == true ? l.cardBothSides : l.cardAudioArriving;
    } else if (h.recordingStarting) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.fiber_manual_record_rounded;
      title = l.cardStartingTitle;
      detail = l.cardStartingDetail;
    } else if (h.inCall) {
      bg = scheme.error;
      fg = scheme.onError;
      icon = Icons.warning_amber_rounded;
      title = l.cardCallNotRecorded;
      detail = h.armed ? l.cardNoAudio : '${h.title}. ${h.detail}';
    } else if (h.armed) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.verified_user_rounded;
      title = l.tipReady;
      detail = l.cardReadyDetail;
    } else if (h.code == 'starting' || h.code == 'checking') {
      bg = scheme.surfaceContainerHigh;
      fg = scheme.onSurface;
      icon = Icons.hourglass_top_rounded;
      title = h.title;
      detail = h.detail;
    } else {
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
      icon = Icons.warning_amber_rounded;
      title = l.tipProblem;
      detail = '${h.title}. ${h.detail}';
      final fix = recovery(h, l, onConnect);
      // Without a direct fix the details are the next step; on the Status page they are right below.
      if (fix != null || onOpen != null) {
        action = FilledButton(
          style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
          onPressed: fix?.run ?? onOpen,
          child: Text(fix?.label ?? l.actionDetails),
        );
      }
    }

    final extras = h.missingExtras.length;
    return Padding(
      padding: padding,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    pulse ? _Pulse(child: Icon(icon, color: scheme.error, size: 30)) : Icon(icon, color: fg, size: 30),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A screen reader says the new state when it changes. Not during a
                          // recording: there the title is a clock that changes every second.
                          Semantics(
                            liveRegion: !pulse,
                            child: Text(
                              title,
                              style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: fg),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(detail, style: tt.bodyMedium?.copyWith(color: fg.withValues(alpha: 0.85))),
                        ],
                      ),
                    ),
                    if (onOpen != null) Icon(Icons.chevron_right_rounded, color: fg.withValues(alpha: 0.6)),
                  ],
                ),
                if (action != null) ...[const SizedBox(height: 14), Padding(padding: const EdgeInsets.only(left: 44), child: action)],
                if (extras > 0 && h.armed && !h.inCall) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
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
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // "Remove animations" in the phone's accessibility settings: the dot stands still.
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(opacity: Tween(begin: 1.0, end: 0.35).animate(c), child: widget.child);
  }
}
