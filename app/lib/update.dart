import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'api.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'update_info.dart';
import 'update_source.dart';
import 'updater.dart';

DateTime? _time(Object? ms) => switch (int.tryParse('${ms ?? ''}')) {
  null => null,
  final v => DateTime.fromMillisecondsSinceEpoch(v),
};

/// The version the user was asked about last, by its number, and when: "20|1798281018028".
(int, DateTime)? offeredFrom(Object? pref) {
  final parts = '${pref ?? ''}'.split('|');
  final number = int.tryParse(parts.first), at = parts.length == 2 ? _time(parts[1]) : null;
  return number == null || at == null ? null : (number, at);
}

/// Whether an update has to wait. It closes the app: a call, a transcript or notes being
/// written, a download and a backup come first.
bool mustNotUpdate(Health? h) =>
    h == null ||
    h.inCall ||
    h.recording ||
    h.textCurrent.isNotEmpty ||
    h.notesCurrent.isNotEmpty ||
    [h.speech, h.notesModel].any((m) => m['state'] == 'downloading' || m['state'] == 'checking') ||
    '${h.backup['running'] ?? ''}'.isNotEmpty;

/// The updater of the app: it asks GitHub, downloads into the app's cache and remembers in the app's settings.
Updater makeUpdater(AppModel model, {UpdateSource? source, Directory? downloads}) {
  final from = source ?? UpdateSource();
  final dir = downloads ?? Directory('${Directory.systemTemp.path}/update');
  Object? pref(String key) => model.health?.prefs[key];
  Future<void> save(String key, String value) async {
    // Known at once: the next look at the state is up to a second away.
    (model.health?.raw['prefs'] as Map?)?[key] = value;
    await Api.setPref(key, value);
  }

  return Updater(
    system: 'android',
    latest: from.latest,
    download: (info, file, {progress, stopped}) => from.download(info, file, dir, progress: progress, stopped: stopped),
    install: (file) => Api.installUpdate(file.path),
    // Somebody in the middle of the first setup has enough to answer.
    enabled: () => model.health != null && pref('autoUpdate') != false && !model.health!.settingUp,
    checkedAt: () => _time(pref('updateCheckedAt')),
    saveChecked: (at) => save('updateCheckedAt', '${at.millisecondsSinceEpoch}'),
    offered: () => offeredFrom(pref('updateOffered')),
    saveOffered: (number, at) => save('updateOffered', '$number|${at.millisecondsSinceEpoch}'),
    busy: () => mustNotUpdate(model.health),
    clear: () async {
      if (await dir.exists()) await dir.delete(recursive: true);
    },
    takeAtOnce: false,
    log: debugPrint,
  );
}

/// Shows the question about a new version over whatever page is open, for as long as [updater] has one.
/// It also tells the updater when the app comes to the front.
class UpdateHost extends StatefulWidget {
  const UpdateHost({super.key, required this.model, required this.updater, required this.child});
  final AppModel model;
  final Updater updater;
  final Widget child;

  @override
  State<UpdateHost> createState() => _UpdateHostState();
}

class _UpdateHostState extends State<UpdateHost> with WidgetsBindingObserver {
  bool open = false, started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.updater.addListener(onUpdate);
    widget.model.addListener(onModel);
    Api.onUpdateEnded((aborted) => widget.updater.installEnded(aborted: aborted));
    onModel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.updater.removeListener(onUpdate);
    widget.model.removeListener(onModel);
    super.dispose();
  }

  /// What the updater has to remember is known with the first state of the app.
  void onModel() {
    if (started || widget.model.health == null) return;
    started = true;
    unawaited(widget.updater.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && started) unawaited(widget.updater.cameToFront());
  }

  Future<void> onUpdate() async {
    if (open || widget.updater.shown == null || !mounted) return;
    open = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(updater: widget.updater),
    );
    open = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The question whether to update, then how far the download is, then what comes next or that it did not work.
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.updater});
  final Updater updater;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  Updater get updater => widget.updater;
  UpdateStage? stage;
  final since = Stopwatch()..start();
  bool gone = false;

  @override
  void initState() {
    super.initState();
    stage = updater.shown?.stage;
    updater.addListener(onUpdate);
  }

  @override
  void dispose() {
    updater.removeListener(onUpdate);
    super.dispose();
  }

  void onUpdate() {
    if (!mounted || gone) return;
    final view = updater.shown;
    if (view == null) {
      gone = true;
      Navigator.pop(context);
      return;
    }
    if (view.stage != stage) since.reset();
    setState(() => stage = view.stage);
  }

  /// It opens by itself and its buttons change under the finger: a tap meant for what was there before does nothing.
  void press(VoidCallback act) {
    if (since.elapsedMilliseconds > 400) act();
  }

  @override
  Widget build(BuildContext context) {
    final view = updater.shown;
    if (view == null) return const SizedBox.shrink();
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final news = newsFor(view.news, l.localeName);
    String mb(int bytes) => '${(bytes / 1048576).round()}';
    TextButton button(String text, VoidCallback act) => TextButton(onPressed: () => press(act), child: Text(text));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) updater.dismiss();
      },
      child: AlertDialog(
        title: Text(view.stage == UpdateStage.offered ? l.updateTitle : l.updatingTitle),
        content: SingleChildScrollView(
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: switch (view.stage) {
                UpdateStage.offered => [
                  Text(l.updateText(view.version, updater.version)),
                  if (news.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(l.updateNews, style: tt.titleSmall),
                    for (final line in news)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const ExcludeSemantics(child: SizedBox(width: 16, child: Text('•'))),
                            Expanded(child: Text(line)),
                          ],
                        ),
                      ),
                  ],
                ],
                UpdateStage.downloading => [
                  Text(l.updateBytes(mb(view.received), mb(view.bytes))),
                  const SizedBox(height: 10),
                  ThinProgress(value: view.bytes > 0 ? view.received / view.bytes : null),
                ],
                UpdateStage.waiting => [Text(l.updateWaiting), const SizedBox(height: 10), const ThinProgress()],
                UpdateStage.installing => [Text(l.updateInstalling)],
                UpdateStage.failed => [Text(l.updateFailed, style: TextStyle(color: scheme.error))],
              },
            ),
          ),
        ),
        actions: switch (view.stage) {
          UpdateStage.offered => [button(l.updateNo, updater.dismiss), FilledButton(onPressed: () => press(updater.accept), child: Text(l.updateYes))],
          UpdateStage.downloading || UpdateStage.waiting => [button(l.cancel, updater.dismiss)],
          UpdateStage.installing || UpdateStage.failed => [button(l.close, updater.dismiss)],
        },
      ),
    );
  }
}

/// Gives the pages the updater of the app. Without one (in a test of a single page) the row that asks is not there.
class UpdateScope extends InheritedWidget {
  const UpdateScope({super.key, required this.updater, required super.child});
  final Updater updater;

  static Updater? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<UpdateScope>()?.updater;

  @override
  bool updateShouldNotify(UpdateScope old) => old.updater != updater;
}

/// The rows in Settings: look for a new version now, and whether the app looks by itself.
class UpdateRows extends StatelessWidget {
  const UpdateRows({super.key, required this.model, required this.updater});
  final AppModel model;
  final Updater updater;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return ListenableBuilder(
      listenable: updater,
      builder: (context, _) => Column(
        children: [
          ListTile(
            title: Text(l.updateCheck),
            subtitle: Semantics(
              liveRegion: true,
              child: Text(
                [
                  l.updateHave(updater.version),
                  switch (updater.note) {
                    UpdateNote.none => '',
                    UpdateNote.checking => l.updateChecking,
                    UpdateNote.latest => l.updateLatest,
                    UpdateNote.cantCheck => l.updateCant,
                  },
                ].where((s) => s.isNotEmpty).join('. '),
              ),
            ),
            trailing: const Icon(Icons.refresh_rounded),
            onTap: updater.note == UpdateNote.checking ? null : updater.checkNow,
          ),
          SwitchListTile(
            title: Text(l.updateAuto),
            subtitle: Text(l.updateAutoD),
            value: model.health?.prefs['autoUpdate'] != false,
            onChanged: (v) async {
              await Api.setPref('autoUpdate', v);
              await model.refresh();
            },
          ),
        ],
      ),
    );
  }
}
