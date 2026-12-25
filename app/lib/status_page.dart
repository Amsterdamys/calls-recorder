import 'package:flutter/material.dart';

import 'adaptive.dart';
import 'api.dart';
import 'l10n/l.dart';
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
        if (h == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final paired = h.paired;
        final connected = h.helperUp;
        final checked = h.helper['checkOk'] == true;
        final p = h.perms;
        final startError = h.link['startError'] as String? ?? '';
        void openConnect() => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupPage(model: widget.model)));
        final fix = recovery(h, l, openConnect);
        final allGranted = h.missingExtras.isEmpty;

        return Scaffold(
          appBar: AppBar(title: Text(l.statusTitle)),
          body: PageBody(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                // The summary that used to sit on the main screen all the time.
                StatusCard(health: h, onConnect: openConnect, onChanged: widget.model.refresh, padding: const EdgeInsets.only(bottom: 12)),
                Section(
                  title: l.sectionRecording,
                  children: [
                    Item(
                      ok: paired || connected,
                      title: l.itemSetup,
                      detail: paired || connected ? l.itemSetupOk : l.itemSetupNo,
                      fix: paired || connected ? null : l.actionSetUp,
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
                      fix: paired && !connected ? fix?.label : null,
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
                      last: true,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: FilledButton.tonalIcon(
                    onPressed: connected && !testing ? test : null,
                    icon: testing
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.play_circle_outline_rounded),
                    label: Text(l.testButton),
                  ),
                ),
                const SizedBox(height: 16),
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
                        last: true,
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
                        last: true,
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: () => Api.fix('appSettings'), child: Text(l.openAppSettings)),
                  ),
                ],
                const SizedBox(height: 16),
                Material(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Icon(Icons.checklist_rounded, color: scheme.primary),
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
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Text(title, style: tt.titleSmall?.copyWith(color: scheme.primary)),
        ),
        Material(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class Item extends StatelessWidget {
  const Item({super.key, required this.ok, required this.title, required this.detail, this.fix, this.onFix, this.last = false, this.quiet = false});

  /// [quiet] makes the button a plain text one: for a choice, not for something to repair.
  final bool ok, last, quiet;
  final String title, detail;
  final String? fix;
  final VoidCallback? onFix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: ok ? scheme.primary : scheme.error,
                  size: 24,
                  semanticLabel: ok ? L.of(context).semOk : L.of(context).semProblem,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: tt.titleMedium),
                    const SizedBox(height: 2),
                    Text(detail, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    // Under the text, not beside it: beside it a long word in Russian or Serbian
                    // would leave the text a column a few letters wide.
                    if (fix != null && quiet)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 48)),
                          onPressed: onFix,
                          child: Text(fix!),
                        ),
                      )
                    else if (fix != null) ...[
                      const SizedBox(height: 8),
                      FilledButton.tonal(onPressed: onFix, child: Text(fix!)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!last) Divider(height: 1, indent: 54, color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ],
    );
  }
}
