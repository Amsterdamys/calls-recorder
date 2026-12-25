import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'adaptive.dart';
import 'api.dart';
import 'l10n/l.dart';
import 'lang.dart';
import 'look.dart';
import 'one_line.dart';
import 'setup.dart';
import 'status_page.dart';

/// A list to choose one of [options] from. Returns null when it was closed without a choice.
Future<T?> pickOne<T>(BuildContext context, String title, Map<T, String> options, T current) => showDialog<T>(
  context: context,
  builder: (c) => SimpleDialog(
    title: Text(title),
    children: [
      for (final e in options.entries)
        // A screen reader says which one is chosen, not only the drawing.
        MergeSemantics(
          child: Semantics(
            inMutuallyExclusiveGroup: true,
            checked: e.key == current,
            child: ListTile(
              leading: Icon(e.key == current ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded),
              title: Text(e.value),
              onTap: () => Navigator.pop(c, e.key),
            ),
          ),
        ),
    ],
  ),
);

/// The language list: "Same as the phone" and the languages of the app, each under its own name.
Future<void> showLanguagePicker(BuildContext context, AppModel model) async {
  final l = L.of(context);
  final current = model.health?.lang ?? '';
  final picked = await pickOne(context, l.language, {'': l.languageSystem, ...languages}, current);
  if (picked == null || picked == current) return;
  await Api.setPref('lang', picked);
  // The Android side works out the language to show; the screens switch as soon as it answers,
  // the notifications on their next update.
  await model.refresh();
}

/// A small "i" beside a setting that needs more words than its row has room for.
class InfoButton extends StatelessWidget {
  const InfoButton({super.key, required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return IconButton(
      tooltip: l.infoAbout(title),
      icon: const Icon(Icons.info_outline_rounded),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(text)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(l.close))],
        ),
      ),
    );
  }
}

/// The recordings that "Delete old recordings" takes away when it is set to [days].
List<Recording> olderThan(List<Recording> all, int days) {
  final limit = DateTime.now().subtract(Duration(days: days));
  return [
    for (final r in all)
      if (!r.star && r.start.isBefore(limit)) r,
  ];
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.model});
  final AppModel model;

  Future<void> set(String key, Object value) async {
    await Api.setPref(key, value);
    await model.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final h = model.health;
        if (h == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final p = h.prefs;
        final quality = (p['quality'] as num?)?.toInt() ?? 64;
        final keep = (p['autoDeleteDays'] as num?)?.toInt() ?? 0;
        final keepChoices = {0: l.never, 30: l.after30, 90: l.after90, 365: l.afterYear};
        // "0.5" in English, "0,5" in Russian and Serbian.
        final mb = NumberFormat('0.0', l.localeName).format(quality * (p['stereo'] == true ? 2 : 1) * 60 / 8 / 1000);

        Widget header(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text(t, style: tt.titleSmall?.copyWith(color: scheme.onSurfaceVariant)),
        );

        return Scaffold(
          appBar: AppBar(title: Text(l.settings)),
          body: PageBody(
            child: ListView(
              padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                header(l.sectionRecording),
                Group(
                  children: [
                    SwitchListTile(
                      title: Text(l.recordCalls),
                      subtitle: Text(l.recordCallsD),
                      value: p['enabled'] != false,
                      onChanged: (v) => set('enabled', v),
                    ),
                    ListTile(
                      title: Text(l.statusTitle),
                      subtitle: Text(h.armed ? l.tipReady : h.title),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StatusPage(model: model))),
                    ),
                    ListTile(
                      title: Text(l.setupGuide),
                      subtitle: Text(l.setupGuideD),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupPage(model: model))),
                    ),
                  ],
                ),
                header(l.secCalls),
                Group(
                  children: [
                    SwitchListTile(
                      title: Text(l.vibrate),
                      subtitle: Text(l.vibrateD),
                      value: p['confirmVibe'] != false,
                      onChanged: (v) => set('confirmVibe', v),
                    ),
                    SwitchListTile(title: Text(l.badge), subtitle: Text(l.badgeD), value: p['badge'] != false, onChanged: (v) => set('badge', v)),
                    SwitchListTile(
                      title: Text(l.confirmSaved),
                      subtitle: Text(l.confirmSavedD),
                      value: p['savedNotice'] != false,
                      onChanged: (v) => set('savedNotice', v),
                    ),
                  ],
                ),
                header(l.secAudio),
                Group(
                  children: [
                    // Not a SwitchListTile: that one is a single thing to a screen reader, and the
                    // info button inside it could not be reached.
                    ListTile(
                      title: Text(l.stereo),
                      subtitle: Text(l.stereoD),
                      onTap: () => set('stereo', p['stereo'] != true),
                      contentPadding: const EdgeInsets.only(left: 16, right: 24),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InfoButton(title: l.stereo, text: l.stereoInfo),
                          Semantics(
                            label: l.stereo,
                            child: Switch(value: p['stereo'] == true, onChanged: (v) => set('stereo', v)),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(l.quality, style: Theme.of(context).listTileTheme.titleTextStyle)),
                              InfoButton(title: l.quality, text: l.qualityInfo),
                            ],
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<int>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(value: 32, label: OneLine(l.qSmall)),
                                ButtonSegment(value: 64, label: OneLine(l.qStandard)),
                                ButtonSegment(value: 96, label: OneLine(l.qHigh)),
                              ],
                              selected: {quality},
                              onSelectionChanged: (s) => set('quality', s.first),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(l.mbPerMinute(mb), style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ],
                ),
                header(l.secText),
                Group(children: [TextRows(model: model)]),
                header(l.secNotes),
                Group(children: [NotesRows(model: model)]),
                header(l.secStorage),
                Group(
                  children: [
                    BackupRows(model: model),
                    ListTile(
                      title: Text(l.deleteOld),
                      subtitle: Text('${keepChoices[keep] ?? l.never}. ${l.deleteOldD}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final v = await pickOne(context, l.deleteOld, keepChoices, keepChoices.containsKey(keep) ? keep : 0);
                        if (v == null || v == keep || !context.mounted) return;
                        // The older recordings go within a second of the choice, so what goes is said first.
                        final gone = v == 0 ? 0 : olderThan(model.recordings, v).length;
                        if (gone > 0 && !await confirm(context, l.deleteManyTitle(gone), l.deleteOldAsk, l.delete, deletes: true)) return;
                        await set('autoDeleteDays', v);
                      },
                    ),
                    ListTile(
                      title: Text(l.folder),
                      subtitle: Text(h.dir.replaceFirst('/storage/emulated/0/', '${l.internalStorage} › ').replaceAll('/', ' › ')),
                    ),
                  ],
                ),
                header(l.secApp),
                Group(
                  children: [
                    ListTile(
                      title: Text(l.language),
                      subtitle: Text(languages[h.lang] ?? l.languageSystem),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showLanguagePicker(context, model),
                    ),
                    ListTile(
                      title: Text(l.undoSetup),
                      subtitle: Text(l.undoSetupD),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: Text(l.undoSetup),
                          content: Text(l.undoText),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c), child: Text(l.close)),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(c);
                                Api.fix('developerOptions');
                              },
                              child: Text(l.s3Button),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListTile(title: Text(l.version), subtitle: Text(h.version)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Back up everything" and "Restore from a backup": two rows that show the job while it runs
/// and say how it ended.
class BackupRows extends StatefulWidget {
  const BackupRows({super.key, required this.model});
  final AppModel model;

  @override
  State<BackupRows> createState() => _BackupRowsState();
}

class _BackupRowsState extends State<BackupRows> {
  bool telling = false;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(onModel);
    // A job may have ended while this page was closed.
    WidgetsBinding.instance.addPostFrameCallback((_) => onModel());
  }

  @override
  void dispose() {
    widget.model.removeListener(onModel);
    super.dispose();
  }

  /// Says once how the last backup or restore ended.
  void onModel() {
    final r = widget.model.health?.backup['result'];
    if (r is! Map || telling || !mounted) return;
    telling = true;
    final l = L.of(context);
    final ok = r['ok'] == true;
    int n(String key) => (r[key] as num?)?.toInt() ?? 0;
    final text = r['kind'] == 'backup'
        ? (ok ? l.backupDone(n('count')) : l.backupFailed)
        : ok
        ? l.restoreDone(n('added'), n('skipped'))
        : (r['why'] == 'notBackup' ? l.restoreNotBackup : l.restoreFailed);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 6)));
    () async {
      try {
        await Api.backupSeen();
        // A restore has added recordings to the list.
        await widget.model.refresh();
      } finally {
        telling = false;
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final b = widget.model.health?.backup ?? const <String, dynamic>{};
    final running = b['running'] as String? ?? '';
    final done = (b['done'] as num?)?.toInt() ?? 0;
    final total = (b['total'] as num?)?.toInt() ?? 0;
    final last = (b['lastMs'] as num?)?.toInt() ?? 0;
    final now = DateTime.now();
    Widget busy(String text, double? part) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(value: part, minHeight: 4),
        ),
      ],
    );
    return Column(
      children: [
        ListTile(
          title: Text(l.backupAll),
          subtitle: running == 'backup'
              ? busy(l.backupRunning(done, total), total > 0 ? done / total : null)
              : Text(
                  '${l.backupAllD} ${last > 0 ? l.backupLast(DateFormat.yMMMd(l.localeName).format(DateTime.fromMillisecondsSinceEpoch(last))) : l.backupNever}',
                ),
          trailing: const Icon(Icons.save_alt_rounded),
          enabled: running.isEmpty,
          onTap: () => Api.backupPick('${l.backupFileName(DateFormat('yyyy-MM-dd').format(now))}.zip'),
        ),
        ListTile(
          title: Text(l.restore),
          subtitle: running == 'restore' ? busy(l.restoreRunning(done), null) : Text(l.restoreD),
          trailing: const Icon(Icons.settings_backup_restore_rounded),
          enabled: running.isEmpty,
          onTap: Api.restorePick,
        ),
      ],
    );
  }
}

/// Asks [title] with a yes and a no. A yes that deletes something is in the colour of a warning.
Future<bool> confirm(BuildContext context, String title, String text, String yes, {bool deletes = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(text)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(L.of(c).cancel)),
          TextButton(
            style: deletes ? TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ==
    true;

/// Megabytes of a one-time download, as shown to the user.
int megabytes(num bytes) => (bytes / 1048576).round();

/// A line of text with a thin bar under it; with no [part] the bar only shows that work goes on.
class BusyLine extends StatelessWidget {
  const BusyLine(this.text, this.part, {super.key});
  final String text;
  final double? part;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(value: part, minHeight: 4),
      ),
    ],
  );
}

/// A button goes under its text, not beside it: beside it a long word in Russian or Serbian
/// leaves the text no room on a narrow phone.
Widget _under(Widget text, Widget button) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text, const SizedBox(height: 10), button, const SizedBox(height: 4)]);

/// One model the app downloads: its maker, name and version, and the one thing that can be done
/// with it now. [model] is what the Android side reports about it.
class ModelRow extends StatelessWidget {
  const ModelRow({
    super.key,
    required this.title,
    required this.model,
    required this.noSpace,
    this.unsupported,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
  });
  final String title, noSpace;
  final Map<String, dynamic> model;

  /// Why this phone cannot run the model, null when it can.
  final String? unsupported;
  final VoidCallback onDownload, onCancel, onDelete;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final state = model['state'] as String? ?? 'missing';
    final name = model['name'] as String? ?? '';
    final total = megabytes((model['total'] as num?) ?? 0);
    final done = megabytes((model['done'] as num?) ?? 0);

    // Which model it is stands in every state of the row.
    Widget named(Widget rest) =>
        name.isEmpty ? rest : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name), const SizedBox(height: 2), rest]);

    return switch (state) {
      'downloading' => ListTile(
        title: Text(title),
        subtitle: named(
          _under(BusyLine(l.speechDownloading(done, total), total > 0 ? done / total : null), OutlinedButton(onPressed: onCancel, child: Text(l.cancel))),
        ),
      ),
      'checking' => ListTile(title: Text(title), subtitle: named(BusyLine(l.speechChecking, null))),
      'ready' => ListTile(
        title: Text(title),
        subtitle: named(Text(unsupported ?? l.speechReady)),
        trailing: IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline_rounded), onPressed: onDelete),
      ),
      _ when unsupported != null => ListTile(title: Text(title), subtitle: named(Text(unsupported!))),
      _ => ListTile(
        title: Text(title),
        subtitle: named(
          _under(
            Text(switch (state == 'failed' ? model['why'] : '') {
              'network' => l.speechFailedNetwork,
              'space' => noSpace,
              'damaged' => l.speechFailedDamaged,
              _ => l.speechMissing(total),
            }, style: state == 'failed' ? TextStyle(color: Theme.of(context).colorScheme.error) : null),
            FilledButton(onPressed: onDownload, child: Text(l.download)),
          ),
        ),
      ),
    };
  }
}

bool _here(Map<String, dynamic> model) => const ['ready', 'downloading', 'checking'].contains(model['state']);

/// The Transcripts rows: the switch, the speech model with its download, and the calls that
/// have no transcript yet.
class TextRows extends StatelessWidget {
  const TextRows({super.key, required this.model});
  final AppModel model;

  /// Asks before a download of this size, then starts it and turns transcripts on.
  Future<void> download(BuildContext context) async {
    final l = L.of(context);
    if (!await confirm(context, l.speechAskTitle, l.speechAskText(megabytes((model.health!.speech['total'] as num?) ?? 0)), l.download)) return;
    await Api.speechStart();
    await Api.setPref('text', true);
    await model.refresh();
  }

  Future<void> remove(BuildContext context) async {
    final l = L.of(context);
    if (!await confirm(context, l.speechDeleteTitle, l.speechDeleteText, l.delete, deletes: true)) return;
    await Api.setPref('text', false);
    // Deleting the model is an answer too: the Setup page does not offer it again.
    await Api.setPref('textSkipped', true);
    await Api.speechDelete();
    await model.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final h = model.health!;
    final unsupported = h.text['unsupported'] == true;
    final waiting = (h.text['waiting'] as num?)?.toInt() ?? 0;
    final missing = (h.text['missing'] as num?)?.toInt() ?? 0;
    final working = h.textCurrent.isNotEmpty;
    return Column(
      children: [
        SwitchListTile(
          title: Text(l.textOn),
          subtitle: Text(l.textOnD),
          value: h.textOn,
          // Turning it on without the model starts with the question about the download.
          onChanged: (v) async {
            if (v && !_here(h.speech)) return download(context);
            await Api.setPref('text', v);
            await model.refresh();
          },
        ),
        ModelRow(
          title: l.speechModel,
          model: h.speech,
          noSpace: l.speechFailedSpace,
          unsupported: unsupported ? l.speechUnsupported : null,
          onDownload: () => download(context),
          onCancel: Api.speechCancel,
          onDelete: () => remove(context),
        ),
        if (h.speechReady && !unsupported && (working || waiting > 0))
          ListTile(title: Text(l.textWaiting(waiting)), subtitle: working ? BusyLine(l.textWorking((h.textOverall * 100).round()), h.textOverall) : null)
        else if (h.speechReady && !unsupported && missing > 0)
          ListTile(
            title: Text(l.textOlder(missing)),
            subtitle: _under(
              Text(l.textOlderD),
              FilledButton(
                onPressed: () async {
                  await Api.transcribe('');
                  await model.refresh();
                },
                child: Text(l.textOlderDo),
              ),
            ),
          ),
      ],
    );
  }
}

/// The Notes rows: the same, for the language model that reads the transcripts.
class NotesRows extends StatelessWidget {
  const NotesRows({super.key, required this.model});
  final AppModel model;

  Future<void> download(BuildContext context) async {
    final l = L.of(context);
    if (!await confirm(context, l.notesAskTitle, l.notesAskText(megabytes((model.health!.notesModel['total'] as num?) ?? 0)), l.download)) return;
    await Api.notesStart();
    await Api.setPref('notes', true);
    await model.refresh();
  }

  Future<void> remove(BuildContext context) async {
    final l = L.of(context);
    if (!await confirm(context, l.notesDeleteTitle, l.notesDeleteText, l.delete, deletes: true)) return;
    await Api.setPref('notes', false);
    await Api.setPref('notesSkipped', true);
    await Api.notesDelete();
    await model.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final h = model.health!;
    final unsupported = h.notes['unsupported'] == true;
    final waiting = (h.notes['waiting'] as num?)?.toInt() ?? 0;
    final missing = (h.notes['missing'] as num?)?.toInt() ?? 0;
    final working = h.notesCurrent.isNotEmpty;
    return Column(
      children: [
        SwitchListTile(
          title: Text(l.notesOn),
          subtitle: Text(h.notesOn && !h.textOn ? l.notesNeedText : l.notesOnD),
          value: h.notesOn,
          onChanged: unsupported && !h.notesOn
              ? null
              : (v) async {
                  if (v && !_here(h.notesModel)) return download(context);
                  await Api.setPref('notes', v);
                  await model.refresh();
                },
        ),
        ModelRow(
          title: l.notesModel,
          model: h.notesModel,
          noSpace: l.notesFailedSpace,
          unsupported: unsupported ? l.notesUnsupported : null,
          onDownload: () => download(context),
          onCancel: Api.notesCancel,
          onDelete: () => remove(context),
        ),
        if (h.notesReady && !unsupported && (working || waiting > 0))
          // One call is read in one go, so until the first is done there is no share to show.
          ListTile(title: Text(l.notesWaiting(waiting)), subtitle: working ? BusyLine(l.notesWorking, h.notesOverall > 0 ? h.notesOverall : null) : null)
        else if (h.notesReady && !unsupported && missing > 0)
          ListTile(
            title: Text(l.notesOlder(missing)),
            subtitle: _under(
              Text(l.notesOlderD),
              FilledButton(
                onPressed: () async {
                  await Api.notesDo('');
                  await model.refresh();
                },
                child: Text(l.notesDo),
              ),
            ),
          ),
      ],
    );
  }
}
