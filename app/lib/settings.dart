import 'package:flutter/material.dart';

import 'api.dart';
import 'setup.dart';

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
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final h = model.health;
        if (h == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final p = h.prefs;
        final quality = (p['quality'] as num?)?.toInt() ?? 64;
        final keep = (p['autoDeleteDays'] as num?)?.toInt() ?? 0;

        Widget header(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 6),
              child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.primary)),
            );

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              header('Recording'),
              SwitchListTile(
                title: const Text('Record calls'),
                subtitle: const Text('Every call, automatically'),
                value: p['enabled'] != false,
                onChanged: (v) => set('enabled', v),
              ),
              ListTile(
                title: const Text('Status and setup'),
                subtitle: Text(h.armed ? 'Ready to record' : h.title),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupPage(model: model))),
              ),
              header('During and after calls'),
              SwitchListTile(
                title: const Text('Vibrate when recording starts'),
                subtitle: const Text('One short buzz once call audio is arriving'),
                value: p['confirmVibe'] != false,
                onChanged: (v) => set('confirmVibe', v),
              ),
              SwitchListTile(
                title: const Text('REC badge on the call screen'),
                subtitle: const Text('Not shown while the phone is locked'),
                value: p['badge'] != false,
                onChanged: (v) => set('badge', v),
              ),
              SwitchListTile(
                title: const Text('Confirm each saved call'),
                subtitle: const Text('A quiet notification after you hang up'),
                value: p['savedNotice'] != false,
                onChanged: (v) => set('savedNotice', v),
              ),
              header('Audio'),
              SwitchListTile(
                title: const Text('Separate channels'),
                subtitle: const Text('You in one ear, the other person in the other'),
                value: p['stereo'] == true,
                onChanged: (v) => set('stereo', v),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Quality', style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 32, label: Text('Small')),
                          ButtonSegment(value: 64, label: Text('Standard')),
                          ButtonSegment(value: 96, label: Text('High')),
                        ],
                        selected: {quality},
                        onSelectionChanged: (s) => set('quality', s.first),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'About ${(quality * (p['stereo'] == true ? 2 : 1) * 60 / 8 / 1000).toStringAsFixed(1)} MB per minute. Applies from the next call.',
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              header('Storage'),
              ListTile(
                title: const Text('Delete old recordings'),
                subtitle: const Text('Starred recordings are always kept'),
                trailing: DropdownButton<int>(
                  value: const [0, 30, 90, 365].contains(keep) ? keep : 0,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(16),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Never')),
                    DropdownMenuItem(value: 30, child: Text('After 30 days')),
                    DropdownMenuItem(value: 90, child: Text('After 90 days')),
                    DropdownMenuItem(value: 365, child: Text('After a year')),
                  ],
                  onChanged: (v) => set('autoDeleteDays', v ?? 0),
                ),
              ),
              ListTile(
                title: const Text('Folder'),
                subtitle: Text(h.dir.replaceFirst('/storage/emulated/0/', 'Internal storage › ').replaceAll('/', ' › ')),
              ),
            ],
          ),
        );
      },
    );
  }
}
