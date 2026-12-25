import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'adaptive.dart';
import 'api.dart';
import 'l10n/l.dart';
import 'lang.dart';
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
        ListTile(
          leading: Icon(e.key == current ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded),
          title: Text(e.value),
          onTap: () => Navigator.pop(c, e.key),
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
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 6),
          child: Text(t, style: tt.titleSmall?.copyWith(color: scheme.primary)),
        );

        return Scaffold(
          appBar: AppBar(title: Text(l.settings)),
          body: PageBody(
            child: ListView(
              padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                header(l.sectionRecording),
                SwitchListTile(title: Text(l.recordCalls), subtitle: Text(l.recordCallsD), value: p['enabled'] != false, onChanged: (v) => set('enabled', v)),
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
                header(l.secCalls),
                SwitchListTile(title: Text(l.vibrate), subtitle: Text(l.vibrateD), value: p['confirmVibe'] != false, onChanged: (v) => set('confirmVibe', v)),
                SwitchListTile(title: Text(l.badge), subtitle: Text(l.badgeD), value: p['badge'] != false, onChanged: (v) => set('badge', v)),
                SwitchListTile(
                  title: Text(l.confirmSaved),
                  subtitle: Text(l.confirmSavedD),
                  value: p['savedNotice'] != false,
                  onChanged: (v) => set('savedNotice', v),
                ),
                header(l.secAudio),
                SwitchListTile(title: Text(l.stereo), subtitle: Text(l.stereoD), value: p['stereo'] == true, onChanged: (v) => set('stereo', v)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.quality, style: tt.bodyLarge),
                      const SizedBox(height: 10),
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
                header(l.secStorage),
                ListTile(
                  title: Text(l.deleteOld),
                  subtitle: Text('${keepChoices[keep] ?? l.never}. ${l.deleteOldD}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final v = await pickOne(context, l.deleteOld, keepChoices, keepChoices.containsKey(keep) ? keep : 0);
                    if (v != null) await set('autoDeleteDays', v);
                  },
                ),
                ListTile(title: Text(l.folder), subtitle: Text(h.dir.replaceFirst('/storage/emulated/0/', '${l.internalStorage} › ').replaceAll('/', ' › '))),
                header(l.secApp),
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
          ),
        );
      },
    );
  }
}
