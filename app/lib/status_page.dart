import 'dart:math';

import 'package:flutter/material.dart';

import 'adaptive.dart';
import 'api.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'setup.dart';
import 'status.dart';

/// Checklist of everything recording depends on, each with a one-tap fix.
class StatusPage extends StatefulWidget {
  const StatusPage({super.key, required this.model});
  final AppModel model;

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  bool testing = false;

  /// The five permissions are folded into one line while all of them are granted.
  bool showPermissions = false;

  Future<void> test() async {
    setState(() => testing = true);
    final r = await Api.selfCheck();
    await widget.model.refresh();
    if (!mounted) return;
    setState(() => testing = false);
    final ok = r['ok'] == true;
    final l = L.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? l.testOk : l.testFailed('${r['detail']}'))));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final h = widget.model.health;
        if (h == null) {
          return Scaffold(
            appBar: PageBar(title: Text(l.statusTitle)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final paired = h.paired;
        final connected = h.helperUp;
        final checked = h.helper['checkOk'] == true;
        final p = h.perms;
        final startError = h.link['startError'] as String? ?? '';
        void openConnect() => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupPage(model: widget.model)));
        final fix = recovery(h, l, openConnect);
        final allGranted = h.missingExtras.isEmpty;

        return Scaffold(
          appBar: PageBar(title: Text(l.statusTitle)),
          body: PageBody(
            child: ListView(
              padding: EdgeInsets.fromLTRB(12, 4, 12, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                // The summary that used to sit on the main screen all the time.
                StatusCard(health: h, onConnect: openConnect, onChanged: widget.model.refresh, padding: const EdgeInsets.only(bottom: 8)),
                Section(
                  title: l.sectionRecording,
                  children: [
                    Item(
                      ok: paired || connected,
                      title: l.itemSetup,
                      detail: paired || connected ? l.itemSetupOk : l.itemSetupNo,
                      // The panel above already has the button that starts it.
                      fix: paired || connected || h.enabled ? null : l.actionSetUp,
                      onFix: openConnect,
                    ),
                    Item(
                      ok: connected,
                      title: l.itemRecorder,
                      detail: connected
                          ? l.s5Done
                          : !paired
                          ? l.itemRecorderWaits
                          : startError.isEmpty
                          ? l.starting
                          : startError,
                      // Until the setup is done there is nothing to judge here yet.
                      pending: !paired && !connected,
                      fix: paired && !connected && !h.enabled ? fix?.label : null,
                      onFix: fix?.run,
                    ),
                    Item(
                      ok: checked,
                      title: l.itemAudio,
                      detail: checked
                          ? l.itemAudioOk
                          : (h.helper['checkDetail'] as String? ?? '').isEmpty
                          ? l.itemAudioNo
                          : h.helper['checkDetail'] as String,
                      pending: !connected,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rowRadius)),
                    ),
                    onPressed: connected && !testing ? test : null,
                    icon: testing
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.play_circle_outline_rounded),
                    label: Text(l.testButton),
                  ),
                ),
                if (!connected)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Text(l.testWaits, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                const SizedBox(height: 12),
                if (allGranted && !showPermissions)
                  Section(
                    title: l.sectionPermissions,
                    children: [
                      Item(
                        ok: true,
                        title: l.permsAllOk,
                        detail: l.permsAllOkD,
                        fix: l.permsShow,
                        quiet: true,
                        onFix: () => setState(() => showPermissions = true),
                      ),
                    ],
                  )
                else
                  Section(
                    title: l.sectionPermissions,
                    children: [
                      Item(
                        ok: p['notifications'] == true,
                        title: l.permNotifications,
                        detail: l.permNotificationsD,
                        fix: p['notifications'] == true ? null : l.allow,
                        onFix: () => Api.fix('notifications'),
                      ),
                      Item(
                        ok: p['allFiles'] == true,
                        title: l.permFiles,
                        detail: l.permFilesD,
                        fix: p['allFiles'] == true ? null : l.allow,
                        onFix: () => Api.fix('allFiles'),
                      ),
                      Item(
                        ok: p['callLog'] == true,
                        title: l.permCallLog,
                        detail: l.permCallLogD,
                        fix: p['callLog'] == true ? null : l.allow,
                        onFix: () => Api.fix('callLog'),
                      ),
                      Item(
                        ok: p['overlay'] == true,
                        title: l.permOverlay,
                        detail: l.permOverlayD,
                        fix: p['overlay'] == true ? null : l.allow,
                        onFix: () => Api.fix('overlay'),
                      ),
                      Item(
                        ok: p['battery'] == true,
                        title: l.permBattery,
                        detail: l.permBatteryD,
                        fix: p['battery'] == true ? null : l.allow,
                        onFix: () => Api.fix('battery'),
                      ),
                      if (allGranted)
                        Padding(
                          padding: const EdgeInsets.only(left: 54),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: QuietLink(l.typeHide, onPressed: () => setState(() => showPermissions = false)),
                          ),
                        ),
                    ],
                  ),
                if (h.missingExtras.isNotEmpty) ...[
                  // Android blocks some switches for an app installed from a file until this is done once.
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(l.restrictedHint, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: QuietLink(l.openAppSettings, onPressed: () => Api.fix('appSettings')),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Material(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(cardRadius),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
                    leading: Icon(Icons.checklist_rounded, color: scheme.onSurface),
                    title: Text(l.setupGuide),
                    subtitle: Text(l.setupGuideD),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: openConnect,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(l.statusFooter, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class Section extends StatelessWidget {
  const Section({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(title),
        Group(padding: EdgeInsets.zero, children: [const SizedBox(height: 6), ...children, const SizedBox(height: 6)]),
      ],
    );
  }
}

class Item extends StatelessWidget {
  const Item({super.key, required this.ok, required this.title, required this.detail, this.fix, this.onFix, this.quiet = false, this.pending = false});

  /// [quiet] makes the button a plain text one: for a choice, not for something to repair.
  /// [pending] is for a check that could not be made yet: neither in order nor a problem.
  final bool ok, quiet, pending;
  final String title, detail;
  final String? fix;
  final VoidCallback? onFix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final look = Look.of(context);
    final l = L.of(context);
    // Three marks told apart by shape as well as by colour: a filled disc with a tick,
    // a ring with an exclamation mark, a dashed ring.
    final Widget mark = ok
        ? Mark(
            size: 24,
            color: look.ok,
            on: look.on,
            child: Icon(Icons.check_rounded, size: 17, semanticLabel: l.semOk),
          )
        : pending
        ? Semantics(
            label: l.semWaits,
            child: CustomPaint(size: const Size(24, 24), painter: _DashedRing(scheme.outline)),
          )
        : Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.error, width: 2),
            ),
            child: Icon(Icons.priority_high_rounded, size: 15, color: scheme.error, semanticLabel: l.semProblem),
          );
    return Padding(
      // A plain link brings its own height for the finger, so the row needs none below it.
      padding: EdgeInsets.fromLTRB(16, 12, 14, fix != null && quiet ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          mark,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tt.titleMedium),
                const SizedBox(height: 3),
                Text(detail, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                // Under the text, not beside it: beside it a long word in Russian or Serbian
                // would leave the text a column a few letters wide.
                if (fix != null && quiet)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: QuietLink(fix!, onPressed: onFix),
                  )
                else if (fix != null) ...[
                  const SizedBox(height: 10),
                  // The repair of a failed check is the one red button on the page.
                  FilledButton(
                    style: ok ? null : FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                    onPressed: onFix,
                    child: Text(fix!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedRing extends CustomPainter {
  const _DashedRing(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = color;
    final ring = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    const dashes = 8;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(ring, i * 2 * pi / dashes, pi / dashes * 0.95, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => old.color != color;
}
