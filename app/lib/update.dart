import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'api.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'update_info.dart';
import 'update_place.dart';
import 'update_private.dart';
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

/// Where the app learns of new versions: GitHub, and for somebody with the update code the storage
/// that is built into the app. A build without such a place asks GitHub alone.
UpdateSources makeSources(AppModel model) => UpdateSources(
  public: UpdateSource(),
  private: kUpdatePlace.isEmpty ? null : PrivateSource(),
  code: () => readCode(model.health?.prefs['updateCode']),
);

/// The update code of this phone, for the pages: whether there is one, what the storage said about
/// it last, and the way to try another and keep it.
class UpdateCodes extends ChangeNotifier {
  UpdateCodes(this.model, this.sources) {
    sources.heard = (_) {
      if (!_closed) notifyListeners();
    };
  }

  final AppModel model;
  final UpdateSources sources;
  bool _closed = false;

  /// Whether this app has a storage a code could lead to.
  bool get hasPlace => sources.hasPlace;

  /// The saved code, or `null`.
  String? get saved => sources.code();

  /// The storage said that there is nothing for the saved code: it was replaced.
  bool get old => saved != null && sources.lastAnswer == PlaceAnswer.noFile;

  /// Whether the list of calls still reminds of the code.
  bool get reminds => hasPlace && saved == null && model.health != null && model.health!.prefs['updateCodeHintClosed'] != true;

  Future<void> _save(String key, Object value) async {
    // Known at once: the next look at the state is up to a second away.
    (model.health?.raw['prefs'] as Map?)?[key] = value;
    await Api.setPref(key, value);
    if (!_closed) notifyListeners();
  }

  /// Asks the storage about [code] (as `readCode` gives it) and keeps it when it fits.
  Future<PlaceAnswer> enter(String code) async {
    final answer = (await sources.tryCode(code)).answer;
    if (answer == PlaceAnswer.found && !_closed) {
      sources.note(code, answer);
      await _save('updateCode', code);
    }
    return answer;
  }

  /// The reminder on the list of calls was closed: it does not come back.
  Future<void> closeHint() => _save('updateCodeHintClosed', true);

  @override
  void dispose() {
    _closed = true;
    sources.heard = null;
    super.dispose();
  }
}

/// The updater of the app: it asks the places in [sources], downloads into the app's cache and
/// remembers in the app's settings.
Updater makeUpdater(AppModel model, {UpdateSources? sources, Directory? downloads}) {
  final from = sources ?? makeSources(model);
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

/// Gives the pages the updater of the app and its update code. Without one (in a test of a single
/// page) the rows that ask are not there.
class UpdateScope extends InheritedWidget {
  const UpdateScope({super.key, required this.updater, this.codes, required super.child});
  final Updater updater;
  final UpdateCodes? codes;

  static Updater? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<UpdateScope>()?.updater;

  static UpdateCodes? codesOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<UpdateScope>()?.codes;

  @override
  bool updateShouldNotify(UpdateScope old) => old.updater != updater || old.codes != codes;
}

/// Opens the dialog for the update code. When a code was accepted it says so, and the app looks
/// for a newer version at once.
Future<void> askUpdateCode(BuildContext context, UpdateCodes codes, Updater? updater) async {
  final messenger = ScaffoldMessenger.of(context);
  final accepted = L.of(context).updateCodeAccepted;
  final taken = await showDialog<bool>(context: context, builder: (_) => UpdateCodeDialog(codes: codes));
  if (taken != true) return;
  messenger.showSnackBar(SnackBar(content: Text(accepted), duration: const Duration(seconds: 3)));
  unawaited(updater?.checkNow());
}

/// One field for the update code. A code is kept only after the storage has said that it fits.
class UpdateCodeDialog extends StatefulWidget {
  const UpdateCodeDialog({super.key, required this.codes});
  final UpdateCodes codes;

  @override
  State<UpdateCodeDialog> createState() => _UpdateCodeDialogState();
}

class _UpdateCodeDialogState extends State<UpdateCodeDialog> {
  final field = TextEditingController();
  bool asking = false;
  String? wrong;

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final l = L.of(context);
    final code = readCode(field.text);
    if (code == null) {
      setState(() => wrong = l.updateCodeShape);
      return;
    }
    setState(() {
      asking = true;
      wrong = null;
    });
    PlaceAnswer answer;
    try {
      answer = await widget.codes.enter(code);
    } catch (_) {
      // The phone could not keep it: nothing was saved, and trying again is the way.
      answer = PlaceAnswer.noAnswer;
    }
    if (!mounted) return;
    if (answer == PlaceAnswer.found) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      asking = false;
      wrong = answer == PlaceAnswer.noFile ? l.updateCodeWrong : l.updateCodeOffline;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // While the storage is being asked the dialog stays: the answer is shown in it.
    return PopScope(
      canPop: !asking,
      child: AlertDialog(
        title: Text(l.updateCode),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.updateCodeAsk),
              const SizedBox(height: 16),
              TextField(
                controller: field,
                autofocus: true,
                enabled: !asking,
                // Latin letters and digits on every keyboard, and no word is suggested in their place.
                keyboardType: TextInputType.visiblePassword,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => save(),
                onChanged: (_) {
                  if (wrong != null) setState(() => wrong = null);
                },
                decoration: InputDecoration(
                  labelText: l.updateCode,
                  hintText: 'XXXX-XXXX-XXXX-XXXX',
                  errorText: wrong,
                  errorMaxLines: 4,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (asking) ...[
                const SizedBox(height: 12),
                Semantics(liveRegion: true, child: Text(l.updateChecking)),
                const SizedBox(height: 8),
                const ThinProgress(),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: asking ? null : () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(onPressed: asking ? null : save, child: Text(l.updateCodeSave)),
        ],
      ),
    );
  }
}

/// On the list of calls until the update code is typed or this is closed: what it is for, and the way to it.
class UpdateCodeReminder extends StatelessWidget {
  const UpdateCodeReminder({super.key, required this.onEnter, required this.onClose});
  final VoidCallback onEnter;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(l.updateCodeHint, style: tt.bodyMedium),
                  ),
                ),
                IconButton(onPressed: onClose, tooltip: l.close, icon: const Icon(Icons.close_rounded)),
              ],
            ),
            const SizedBox(height: 4),
            OutlinedButton(onPressed: onEnter, child: Text(l.updateCodeEnter)),
          ],
        ),
      ),
    );
  }
}

/// The rows in Settings: look for a new version now, whether the app looks by itself, and the update code.
class UpdateRows extends StatelessWidget {
  const UpdateRows({super.key, required this.model, required this.updater});
  final AppModel model;
  final Updater updater;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final codes = UpdateScope.codesOf(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([updater, codes]),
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
          if (codes != null && codes.hasPlace)
            ListTile(
              title: Text(l.updateCode),
              subtitle: Semantics(
                liveRegion: true,
                child: codes.saved == null
                    ? Text(l.updateCodeNone)
                    : codes.old
                    ? Text(l.updateCodeOld, style: TextStyle(color: scheme.error))
                    : Text(l.updateCodeOn),
              ),
              trailing: const Icon(Icons.key_rounded),
              onTap: () => askUpdateCode(context, codes, updater),
            ),
        ],
      ),
    );
  }
}
