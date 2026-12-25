import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'api.dart';
import 'home.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'settings.dart';

/// One call on a page of its own: the player at the top, in the tone of the call, and under
/// it what was said. Tapping a line plays the call from there.
class CallPage extends StatefulWidget {
  const CallPage({super.key, required this.model, required this.player, required this.recording});
  final AppModel model;
  final AudioPlayer player;
  final Recording recording;

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  Transcript? transcript;
  bool loaded = false;

  /// The user asked for this call's transcript on this page.
  bool asked = false;
  bool? _had;

  Recording get r => widget.recording;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(onModel);
    load();
  }

  @override
  void dispose() {
    widget.model.removeListener(onModel);
    super.dispose();
  }

  /// The transcript is read again when the phone has just written it.
  void onModel() {
    final has = widget.model.texts.containsKey(r.key);
    if (has != _had) load();
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    _had = widget.model.texts.containsKey(r.key);
    Transcript? t;
    try {
      t = await Api.transcript(r.key);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      transcript = t;
      loaded = true;
      if (t != null) asked = false;
    });
  }

  Future<void> ask() async {
    setState(() {
      asked = true;
      transcript = null;
    });
    await Api.transcribe(r.key);
    await widget.model.refresh();
  }

  Future<void> copy() async {
    await Clipboard.setData(ClipboardData(text: transcript!.text));
    // Android 13 and newer confirm a copy with their own panel.
    if (!mounted || (widget.model.health?.sdk ?? 0) >= 33) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.of(context).textCopied), duration: const Duration(seconds: 2)));
  }

  void jump(TextLine line) {
    widget.player.seek(line.at);
    widget.player.play();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    final look = Look.of(context);
    final tone = look.tone(r);
    final h = widget.model.health;
    final t = transcript;
    final soft = tt.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    Widget body;
    if (!loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else if (t != null && t.lines.isNotEmpty) {
      body = StreamBuilder<Duration>(
        stream: widget.player.positionStream,
        builder: (context, snap) {
          final pos = snap.data ?? Duration.zero;
          // The line being spoken: the last one that has begun.
          var now = -1;
          for (var i = 0; i < t.lines.length; i++) {
            if (t.lines[i].at <= pos) now = i;
          }
          if (now >= 0 && pos > t.lines[now].at + t.lines[now].length + const Duration(seconds: 2)) now = -1;
          return ListView.builder(
            padding: EdgeInsets.fromLTRB(12, 4, 12, 24 + MediaQuery.paddingOf(context).bottom),
            itemCount: t.lines.length + 1,
            itemBuilder: (context, i) {
              if (i == t.lines.length) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                  child: Text(l.textNote, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                );
              }
              final line = t.lines[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(rowRadius),
                    side: i == now ? BorderSide(color: tone.strong, width: 2.5) : BorderSide(color: scheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => jump(line),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 46,
                            child: Text(
                              clock(line.at),
                              style: tt.labelMedium?.copyWith(
                                color: tone.strong,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                height: 1.6,
                              ),
                            ),
                          ),
                          Expanded(child: Text(line.text, style: tt.bodyLarge)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } else {
      // No text to show: say why, and offer the one thing that changes it.
      final working = h?.textCurrent == r.key;
      final ready = h?.speechReady == true;
      final String words;
      Widget? action;
      if (t != null && t.failed) {
        words = l.textFailed;
        action = FilledButton(onPressed: ask, child: Text(l.textRetry));
      } else if (t != null) {
        words = l.textNone;
      } else if (working) {
        words = l.textWorking(h!.textPercent);
        action = SizedBox(
          width: 220,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(value: h.textPercent / 100, minHeight: 4, color: tone.strong),
          ),
        );
      } else if (!ready) {
        words = h?.text['unsupported'] == true ? l.speechUnsupported : l.textOff;
        if (h?.text['unsupported'] != true) {
          action = FilledButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(model: widget.model))),
            child: Text(l.textSetUp),
          );
        }
      } else if (asked) {
        words = l.textQueued;
      } else {
        words = l.textNote;
        action = FilledButton(onPressed: ask, child: Text(l.textDo));
      }
      body = SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 36, 24, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          children: [
            Icon(Icons.notes_rounded, size: 44, color: scheme.outline),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Text(words, textAlign: TextAlign.center, style: soft),
            ),
            if (action != null) ...[const SizedBox(height: 18), action],
          ],
        ),
      );
    }

    // The phone's clock and battery sit on the coloured top of this page, so they take the
    // colour that shows on it.
    final dark = ThemeData.estimateBrightnessForColor(tone.strong) == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        body: Column(
          children: [
            // The top of the page is the player itself, in the strong colour of the call.
            Material(
              color: tone.strong,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(panelRadius)),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                            color: look.on,
                            icon: const Icon(Icons.expand_more_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          if (t != null && t.lines.isNotEmpty)
                            IconButton(tooltip: l.textCopy, color: look.on, icon: const Icon(Icons.copy_rounded), onPressed: copy),
                          IconButton(
                            tooltip: l.menuShare,
                            color: look.on,
                            icon: const Icon(Icons.share_rounded),
                            onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(r.path)])),
                          ),
                        ],
                      ),
                    ),
                    PlayerBar(player: widget.player, recording: r, onClose: null),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(l.textTitle, style: tt.titleSmall?.copyWith(color: scheme.onSurfaceVariant)),
              ),
            ),
            Expanded(child: PageBody(child: body)),
          ],
        ),
      ),
    );
  }
}

/// Lower case and without the marks of Serbian and Russian letters, letter for letter, so that
/// "racun" is found in "Račun" at the same place.
String plain(String s) {
  const from = 'čćšžđё', to = 'ccszdе';
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final r in lower.runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    out.write(i < 0 ? ch : to[i]);
  }
  return out.toString();
}

/// The words of [query] marked in [text], for a line found by the search.
List<InlineSpan> markWords(String text, String query, TextStyle? marked) {
  final words = plain(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final lower = plain(text);
  // Where a letter of the text belongs to a word that was searched for.
  final on = List<bool>.filled(text.length, false);
  if (lower.length == text.length) {
    for (final w in words) {
      var from = 0;
      while (true) {
        final i = lower.indexOf(w, from);
        if (i < 0) break;
        for (var k = i; k < i + w.length; k++) {
          on[k] = true;
        }
        from = i + w.length;
      }
    }
  }
  final spans = <InlineSpan>[];
  var start = 0;
  for (var i = 1; i <= text.length; i++) {
    if (i == text.length || on[i] != on[start]) {
      spans.add(TextSpan(text: text.substring(start, i), style: on[start] ? marked : null));
      start = i;
    }
  }
  return spans;
}
