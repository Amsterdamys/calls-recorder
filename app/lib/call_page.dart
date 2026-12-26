import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'api.dart';
import 'call_progress.dart';
import 'follow.dart';
import 'home.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'settings.dart';

/// One call on a page of its own: the player at the top, in the tone of the call, and under
/// it what was said. Tapping a line plays the call from there.
class CallPage extends StatefulWidget {
  const CallPage({super.key, required this.model, required this.player, required this.recording, required this.onStar, required this.onDelete});
  final AppModel model;
  final AudioPlayer player;
  final Recording recording;
  final Future<void> Function(Recording) onStar;

  /// Asks first; true when the recording is gone, and the page of it with it.
  final Future<bool> Function(Recording) onDelete;

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  Transcript? transcript;
  Notes? notes;
  bool loaded = false;

  /// The user asked for this call's transcript on this page.
  bool asked = false, askedNotes = false;
  bool? _had, _hadNotes;

  /// As the list has it now: the star may have changed since the page was opened.
  Recording get r => widget.model.recordings.firstWhere((e) => e.key == widget.recording.key, orElse: () => widget.recording);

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

  /// The transcript and the notes are read again when the phone has just written them.
  void onModel() {
    final has = widget.model.texts.containsKey(r.key);
    if (has != _had || widget.model.topics.containsKey(r.key) != _hadNotes) load();
    see();
    if (mounted) setState(() {});
  }

  /// Whoever has the finished text in front of them needs no mark in the list any more.
  void see() {
    final h = widget.model.health;
    if (h == null || transcript == null || !h.fresh.contains(r.key) || rowBusy(h, r.key, L.of(context)) != null) return;
    Api.seen(r.key).ignore();
  }

  Future<void> load() async {
    _had = widget.model.texts.containsKey(r.key);
    _hadNotes = widget.model.topics.containsKey(r.key);
    Transcript? t;
    Notes? n;
    try {
      t = await Api.transcript(r.key);
      n = await Api.notes(r.key);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      transcript = t;
      notes = n;
      loaded = true;
      if (t != null) asked = false;
      if (n != null) askedNotes = false;
    });
    see();
  }

  Future<void> ask() async {
    setState(() {
      asked = true;
      transcript = null;
    });
    await Api.transcribe(r.key);
    await widget.model.refresh();
  }

  /// The old text goes before the new one is there, so this is asked first.
  Future<void> askAgain() async {
    final l = L.of(context);
    if (await confirm(context, l.textAgainAsk, l.textAgainWarning, l.textAgain, deletes: true) && mounted) await ask();
  }

  Future<void> askNotes() async {
    setState(() {
      askedNotes = true;
      notes = null;
    });
    await Api.notesDo(r.key);
    await widget.model.refresh();
  }

  Future<void> copyNotes(L l) {
    final n = notes!;
    String part(String title, List<String> lines) => '\n\n$title\n${lines.map((e) => '- $e').join('\n')}';
    return copy(
      '${n.topic}\n${n.summary}'
      '${n.facts.isEmpty ? '' : part(l.notesFacts, n.facts)}'
      '${n.todo.isEmpty ? '' : part(l.notesTodo, n.todo)}'
      '${n.open.isEmpty ? '' : part(l.notesOpen, n.open)}',
      l.notesCopied,
    );
  }

  Future<void> copy(String text, String said) async {
    await Clipboard.setData(ClipboardData(text: text));
    // Android 13 and newer confirm a copy with their own panel.
    if (!mounted || (widget.model.health?.sdk ?? 0) >= 33) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(said), duration: const Duration(seconds: 2)));
  }

  Future<void> delete() async {
    if (await widget.onDelete(r) && mounted) Navigator.pop(context);
  }

  /// Which sentence is being said, or -1 in a silence.
  int lineAt(Duration pos) {
    final lines = transcript?.lines ?? const <TextLine>[];
    // The last one that has begun, unless it has been silent for a while since.
    final now = lines.lastIndexWhere((l) => l.at <= pos);
    return now >= 0 && pos > lines[now].at + lines[now].length + const Duration(seconds: 2) ? -1 : now;
  }

  void jump(TextLine line) {
    widget.player.seek(line.at);
    widget.player.play();
  }

  /// The notes of the call, or the way to them. Null on a phone that cannot write any.
  Widget? notesPart(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    final tone = Look.of(context).tone(r);
    final h = widget.model.health;
    final n = notes;
    final soft = tt.bodySmall?.copyWith(color: scheme.onSurface.withValues(alpha: 0.74));

    Widget part(String title, IconData icon, List<String> lines) => Padding(
      padding: const EdgeInsets.only(top: 14, right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tt.titleSmall?.copyWith(color: tone.strong)),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(icon, size: 18, color: tone.strong),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(line, style: tt.bodyLarge)),
                ],
              ),
            ),
        ],
      ),
    );

    final List<Widget> inside;
    if (n != null && n.topic.isNotEmpty) {
      inside = [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(n.topic, style: tt.titleMedium),
              ),
            ),
            IconButton(tooltip: l.notesCopy, icon: const Icon(Icons.copy_rounded), onPressed: () => copyNotes(l)),
          ],
        ),
        if (n.summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 12),
            child: Text(n.summary, style: tt.bodyMedium),
          ),
        if (n.facts.isNotEmpty) part(l.notesFacts, Icons.push_pin_outlined, n.facts),
        if (n.todo.isNotEmpty) part(l.notesTodo, Icons.arrow_forward_rounded, n.todo),
        if (n.open.isNotEmpty) part(l.notesOpen, Icons.help_outline_rounded, n.open),
        Padding(
          padding: const EdgeInsets.only(top: 14, right: 12),
          child: Text(l.notesNote, style: soft),
        ),
      ];
    } else {
      final String words;
      Widget? action;
      final busy = h == null ? null : rowBusy(h, r.key, l);
      if (busy != null) {
        words = busy.label(l);
        action = CallProgress(busy, color: tone.strong);
      } else if (askedNotes) {
        words = l.textQueued;
      } else if (n != null && !n.failed) {
        words = l.notesNone;
      } else if (h == null || h.notes.isEmpty || h.notes['unsupported'] == true) {
        return null;
      } else if (!h.notesReady) {
        words = l.notesOffer;
        action = OutlinedButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(model: widget.model))),
          child: Text(l.notesSetUp),
        );
      } else {
        words = n == null ? l.notesOffer : l.notesFailed;
        action = FilledButton(onPressed: askNotes, child: Text(n == null ? l.notesDo : l.textRetry));
      }
      inside = [
        Padding(
          padding: const EdgeInsets.only(top: 14, right: 12),
          child: Semantics(liveRegion: true, child: Text(words, style: tt.bodyMedium)),
        ),
        if (action != null) Padding(padding: const EdgeInsets.only(top: 10, right: 12), child: action),
      ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Heading(l.notesTitle, padding: const EdgeInsets.fromLTRB(8, 12, 8, 6)),
        // In the light tint of the call: written about it, not said in it.
        Material(
          color: tone.tint,
          borderRadius: BorderRadius.circular(rowRadius),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 2, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: inside),
          ),
        ),
      ],
    );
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
      body = FollowingLines(
        player: widget.player,
        lineAt: lineAt,
        count: t.lines.length,
        onLine: (i) => jump(t.lines[i]),
        // First what the call comes down to, then the call word for word.
        head: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?notesPart(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 0, 0),
              child: Row(
                children: [
                  Expanded(child: Heading(l.textTitle, padding: EdgeInsets.zero)),
                  IconButton(
                    tooltip: l.textCopy,
                    icon: Icon(Icons.copy_rounded, color: scheme.onSurfaceVariant),
                    onPressed: () => copy(t.text(l.textYou, r.titleOr(l.textOther)), l.textCopied),
                  ),
                  if (h?.speechReady == true)
                    IconButton(
                      tooltip: l.textAgain,
                      icon: Icon(Icons.refresh_rounded, color: scheme.onSurfaceVariant),
                      onPressed: askAgain,
                    ),
                ],
              ),
            ),
          ],
        ),
        foot: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
          child: Text(l.textNote, style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ),
        line: (context, i, now, tap) {
          final line = t.lines[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: scheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(rowRadius),
                side: now ? BorderSide(color: tone.strong, width: 2.5) : BorderSide(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Semantics(
                selected: now,
                onTapHint: l.play,
                child: InkWell(
                  onTap: tap,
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Said once, where the speaker changes.
                              if (line.who != 0 && (i == 0 || t.lines[i - 1].who != line.who))
                                Padding(
                                  padding: const EdgeInsets.only(top: 2, bottom: 2),
                                  child: Text(
                                    line.who == 1 ? l.textYou : r.titleOr(l.textOther),
                                    style: tt.labelMedium?.copyWith(color: line.who == 1 ? scheme.onSurface : tone.strong, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              Text(line.text, style: tt.bodyLarge),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    } else {
      // No text to show: say why, and offer the one thing that changes it.
      final busy = h == null ? null : rowBusy(h, r.key, l);
      final ready = h?.speechReady == true;
      final String words;
      Widget? action;
      if (t != null && t.failed) {
        words = l.textFailed;
        action = FilledButton(onPressed: ask, child: Text(l.textRetry));
      } else if (t != null) {
        words = l.textNone;
      } else if (busy != null) {
        words = busy.label(l);
        action = SizedBox(width: 220, child: CallProgress(busy, color: tone.strong));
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
        words = l.textNotYet;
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
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: true,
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
                    PageBody(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                              color: look.on,
                              icon: const BackButtonIcon(),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const Spacer(),
                            if (r.number.isNotEmpty)
                              IconButton(
                                tooltip: l.menuCall,
                                color: look.on,
                                icon: const Icon(Icons.call_rounded),
                                onPressed: () {
                                  if (widget.player.playing) widget.player.pause();
                                  dialNumber(context, r);
                                },
                              ),
                            IconButton(
                              tooltip: r.star ? l.menuUnstar : l.menuStar,
                              color: look.on,
                              icon: Icon(r.star ? Icons.star_rounded : Icons.star_border_rounded),
                              onPressed: () => widget.onStar(r),
                            ),
                            IconButton(
                              tooltip: l.menuShare,
                              color: look.on,
                              icon: const Icon(Icons.share_rounded),
                              onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(r.path)])),
                            ),
                            IconButton(tooltip: l.delete, color: look.on, icon: const Icon(Icons.delete_outline_rounded), onPressed: delete),
                          ],
                        ),
                      ),
                    ),
                    PlayerBar(player: widget.player, recording: r, onClose: null),
                  ],
                ),
              ),
            ),
            // Over a transcript this heading scrolls with it, under the notes.
            if (t == null || t.lines.isEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Heading(l.textTitle, padding: const EdgeInsets.fromLTRB(20, 16, 20, 6)),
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

/// The calls whose topic holds every word of [query].
Set<String> topicsWith(Map<String, String> topics, String query) {
  final words = plain(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return const {};
  return {
    for (final e in topics.entries)
      if (words.every(plain(e.value).contains)) e.key,
  };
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
