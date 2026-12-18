import 'package:flutter/material.dart';

import 'api.dart';

/// Checklist of everything recording depends on, each with a one-tap fix.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.model});
  final AppModel model;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  bool testing = false;

  Future<void> test() async {
    setState(() => testing = true);
    final r = await Api.selfCheck();
    await widget.model.refresh();
    if (!mounted) return;
    setState(() => testing = false);
    final ok = r['ok'] == true;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Call audio is available. The next call will be recorded.' : 'Test failed: ${r['detail']}'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final h = widget.model.health;
        if (h == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final sz = h.shizuku;
        final installed = sz['installed'] == true;
        final running = sz['running'] == true;
        final permitted = sz['permission'] == true;
        final connected = h.helper.isNotEmpty;
        final checked = h.helper['checkOk'] == true;
        final p = h.perms;

        return Scaffold(
          appBar: AppBar(title: const Text('Status')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _Section(
                title: 'Recording',
                children: [
                  _Item(
                    ok: installed,
                    title: 'Shizuku installed',
                    detail: 'The helper app that gives access to call audio.',
                  ),
                  _Item(
                    ok: running,
                    title: 'Shizuku running',
                    detail: running ? 'Stops when the phone restarts.' : 'It stops when the phone restarts. Open Shizuku and start it.',
                    fix: installed && !running ? 'Open' : null,
                    onFix: () => Api.fix('shizukuOpen'),
                  ),
                  _Item(
                    ok: permitted,
                    title: 'Access granted',
                    detail: 'Call Recorder is allowed to use Shizuku.',
                    fix: running && !permitted ? 'Allow' : null,
                    onFix: () => Api.fix('shizukuPermission'),
                  ),
                  _Item(
                    ok: connected,
                    title: 'Recorder running',
                    detail: connected ? 'Runs on its own, even if this app is closed.' : 'Starts as soon as Shizuku access is available.',
                  ),
                  _Item(
                    ok: checked,
                    title: 'Call audio available',
                    detail: checked
                        ? 'Checked automatically every few minutes.'
                        : (h.helper['checkDetail'] as String? ?? '').isEmpty
                            ? 'Not checked yet.'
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
                  label: const Text('Test call audio now'),
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Permissions',
                children: [
                  _Item(
                    ok: p['notifications'] == true,
                    title: 'Notifications',
                    detail: 'Status icon and the warning when a call is not recorded.',
                    fix: p['notifications'] == true ? null : 'Allow',
                    onFix: () => Api.fix('notifications'),
                  ),
                  _Item(
                    ok: p['allFiles'] == true,
                    title: 'File access',
                    detail: 'Needed to list and play the recordings.',
                    fix: p['allFiles'] == true ? null : 'Allow',
                    onFix: () => Api.fix('allFiles'),
                  ),
                  _Item(
                    ok: p['callLog'] == true,
                    title: 'Call log',
                    detail: 'Shows who each call was with.',
                    fix: p['callLog'] == true ? null : 'Allow',
                    onFix: () => Api.fix('callLog'),
                  ),
                  _Item(
                    ok: p['overlay'] == true,
                    title: 'Display over other apps',
                    detail: 'The REC badge on the call screen.',
                    fix: p['overlay'] == true ? null : 'Allow',
                    onFix: () => Api.fix('overlay'),
                  ),
                  _Item(
                    ok: p['battery'] == true,
                    title: 'No battery restrictions',
                    detail: 'Keeps the status and warnings alive in the background.',
                    fix: p['battery'] == true ? null : 'Allow',
                    onFix: () => Api.fix('battery'),
                    last: true,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'After the phone restarts, recording stays off until Shizuku is running again. '
                  'You get a warning notification whenever calls are not being recorded.',
                  style: TextStyle(fontSize: 13, height: 1.45, color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.primary)),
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

class _Item extends StatelessWidget {
  const _Item({required this.ok, required this.title, required this.detail, this.fix, this.onFix, this.last = false});
  final bool ok, last;
  final String title, detail;
  final String? fix;
  final VoidCallback? onFix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Icon(
                ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                color: ok ? scheme.primary : scheme.error,
                size: 24,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(detail, style: TextStyle(fontSize: 13, height: 1.35, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              if (fix != null) ...[const SizedBox(width: 8), FilledButton.tonal(onPressed: onFix, child: Text(fix!))],
            ],
          ),
        ),
        if (!last) Divider(height: 1, indent: 54, color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ],
    );
  }
}
