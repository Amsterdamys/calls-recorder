import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'api.dart';
import 'call_page.dart';
import 'call_progress.dart';
import 'l10n/l.dart';
import 'look.dart';
import 'motion.dart';
import 'one_line.dart';
import 'settings.dart';
import 'setup.dart';
import 'status.dart';
import 'status_page.dart';
import 'steady.dart';
import 'update.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.model, this.openSetupFirst = true});
  final AppModel model;

  /// On a phone where the setup was never done, the Setup page opens by itself at the start.
  final bool openSetupFirst;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final player = AudioPlayer();
  final searchCtl = TextEditingController();
  Recording? current;
  bool searching = false;
  bool starredOnly = false;
  Direction direction = Direction.all;
  String query = '';

  /// The calls in which the words of [query] were said, with the lines that hold them.
  Map<String, List<TextLine>> hits = const {};
  Timer? _searching;

  /// The keys of the recordings ticked after a long press; empty when nothing is being selected.
  final selected = <String>{};
  bool setupOffered = false;
  int shownCall = 0;

  AppModel get model => widget.model;

  @override
  void initState() {
    super.initState();
    model.addListener(onModel);
    // The state may be known already when this page is built.
    WidgetsBinding.instance.addPostFrameCallback((_) => onModel());
  }

  /// What the state of the phone asks this page to do by itself.
  void onModel() {
    final h = model.health;
    if (h == null || !mounted) return;
    if (!setupOffered) {
      setupOffered = true;
      if (h.settingUp && widget.openSetupFirst) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) openConnect();
        });
      }
    }
    if (h.open > 0 && h.open != shownCall && model.loaded) {
      shownCall = h.open;
      showCall(h.open);
    }
  }

  /// The "Call recorded" notification was tapped: bring that call up in the player, not playing yet.
  Future<void> showCall(int startMs) async {
    await Api.opened();
    await model.reload();
    if (!mounted) return;
    Recording? hit;
    for (final r in model.recordings) {
      final off = (r.start.millisecondsSinceEpoch - startMs).abs();
      if (off < 15000 && (hit == null || off < (hit.start.millisecondsSinceEpoch - startMs).abs())) hit = r;
    }
    if (hit == null) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() {
      current = hit;
      direction = Direction.all;
      starredOnly = false;
      searching = false;
      query = '';
      searchCtl.clear();
      selected.clear();
    });
    try {
      await player.pause();
      await player.setFilePath(hit.path);
    } catch (_) {}
  }

  /// What the list shows with the filters and the search as they are now.
  List<Recording> get shown => filterRecordings(
    model.recordings,
    direction: direction,
    starredOnly: starredOnly,
    query: query,
    said: {...hits.keys, ...topicsWith(model.topics, query)},
  );

  /// Changes what the list shows. A recording that is no longer in it is no longer ticked:
  /// nothing is deleted or shared that the user cannot see.
  void narrow(VoidCallback change) => setState(() {
    change();
    if (selected.isNotEmpty) selected.retainAll({for (final r in shown) r.key});
  });

  List<Recording> get picked => model.recordings.where((r) => selected.contains(r.key)).toList();

  void toggle(Recording r) => setState(() => selected.contains(r.key) ? selected.remove(r.key) : selected.add(r.key));

  /// Deletes one recording; false when the phone did not let it go.
  Future<bool> erase(Recording r) async {
    try {
      return await Api.delete(r);
    } catch (_) {
      return false;
    }
  }

  void tellNotDeleted() {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.of(context).deleteFailed)));
  }

  /// What goes with the recordings, and that it is for good.
  String deleteWarning(List<Recording> items) {
    final written = items.any((r) => model.texts[r.key] == 'ok');
    return written ? L.of(context).deleteWithText : L.of(context).deleteFinal;
  }

  Future<void> removePicked() async {
    final l = L.of(context);
    final items = picked;
    if (items.isEmpty) return;
    if (!await confirm(context, l.deleteManyTitle(items.length), deleteWarning(items), l.delete, deletes: true)) return;
    var all = true;
    for (final r in items) {
      if (current?.key == r.key) await closePlayer();
      all = await erase(r) && all;
    }
    if (!all) tellNotDeleted();
    if (mounted) setState(selected.clear);
    await model.reload();
  }

  /// Stars all the ticked recordings; when all of them have a star already, takes the stars away.
  Future<void> starPicked() async {
    final items = picked;
    final star = !items.every((r) => r.star);
    for (final r in items) {
      await Api.star(r, star);
    }
    if (mounted) setState(selected.clear);
    await model.reload();
  }

  Future<void> sharePicked() async {
    final files = [for (final r in picked) XFile(r.path)];
    if (files.isEmpty) return;
    setState(selected.clear);
    await SharePlus.instance.share(ShareParams(files: files));
  }

  @override
  void dispose() {
    model.removeListener(onModel);
    _searching?.cancel();
    player.dispose();
    searchCtl.dispose();
    super.dispose();
  }

  Future<void> play(Recording r) async {
    if (current?.key == r.key) return playOrPause(player);
    setState(() => current = r);
    try {
      await player.setFilePath(r.path);
      await player.play();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.of(context).openFailed)));
      setState(() => current = null);
    }
  }

  /// The search box changed: names and numbers are matched at once, the transcripts a moment
  /// later, when the typing has paused.
  void search(String v) {
    narrow(() {
      query = v;
      if (v.trim().isEmpty) hits = const {};
    });
    _searching?.cancel();
    if (v.trim().isEmpty || !model.texts.containsValue('ok')) return;
    _searching = Timer(const Duration(milliseconds: 250), () async {
      try {
        final found = await Api.searchText(v);
        if (mounted && query == v) narrow(() => hits = found);
      } catch (_) {}
    });
  }

  /// Opens the page of one call, with its transcript. With [at], it plays from that moment.
  /// The page has a player of its own; the bar at the bottom of the list is for a recording
  /// that was started from the list, and stays only when this is the same one.
  Future<void> openCall(Recording r, {Duration? at}) async {
    final own = current?.key != r.key;
    if (own) setState(() => current = null);
    // The page opens at once; the sound is ready a moment later.
    var open = true;
    Future<void> load() async {
      try {
        if (own) {
          await player.pause();
          await player.setFilePath(r.path);
        }
        if (at != null && open) {
          await player.seek(at);
          if (open) player.play();
        }
      } catch (_) {}
    }

    unawaited(load());
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CallPage(model: model, player: player, recording: r, onStar: toggleStar, onDelete: remove),
      ),
    );
    open = false;
    // What was played on that page ends with it.
    if (own && mounted && current == null) await player.stop();
  }

  Future<void> closePlayer() async {
    // The bar goes at once, the player may take a moment to let go of the file.
    setState(() => current = null);
    await player.stop();
  }

  /// Back to the whole list, from a filter or a search that left nothing.
  void showAll() => setState(() {
    direction = Direction.all;
    starredOnly = false;
    searching = false;
    query = '';
    hits = const {};
    searchCtl.clear();
  });

  void closeSearch() => setState(() {
    searching = false;
    query = '';
    hits = const {};
    searchCtl.clear();
  });

  /// Asks, then deletes; true when the recording is gone.
  Future<bool> remove(Recording r) async {
    final l = L.of(context);
    final what = '${r.titleOr(l.unknownNumber)} · ${dayLabel(r.start, l)}, ${timeLabel(context, r.start)}';
    if (!await confirm(context, l.deleteTitle, '$what\n\n${deleteWarning([r])}', l.delete, deletes: true)) return false;
    // On its own page a recording plays without being the one of the list.
    if (current?.key == r.key) await closePlayer();
    if (current == null) await player.stop();
    final gone = await erase(r);
    if (!gone) tellNotDeleted();
    await model.reload();
    return gone;
  }

  Future<void> toggleStar(Recording r) async {
    await Api.star(r, !r.star);
    await model.reload();
  }

  /// Pauses what is playing: it would go on in the user's ear while they dial.
  Future<void> dial(Recording r) async {
    if (player.playing) unawaited(player.pause());
    await dialNumber(context, r);
  }

  Future<void> copyNumber(Recording r) async {
    await Clipboard.setData(ClipboardData(text: r.number));
    // Android 13 and newer confirm a copy with their own panel, which would cover this message.
    if (!mounted || (model.health?.sdk ?? 0) >= 33) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.of(context).copied(r.number)), duration: const Duration(seconds: 2)));
  }

  void openSetup() => Navigator.push(context, MaterialPageRoute(builder: (_) => StatusPage(model: model)));
  void openConnect() => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupPage(model: model)));
  void openSettings() => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(model: model)));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final h = model.health;
        final items = shown;

        final slivers = <Widget>[
          // Shown only during a call and when calls would not be recorded; otherwise the icon in the bar is enough.
          if (h != null && h.needsPanel)
            SliverToBoxAdapter(
              child: StatusCard(
                health: h,
                onOpen: openSetup,
                onConnect: openConnect,
                onChanged: model.refresh,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              ),
            ),
          // Recording works but the setup has a step left: the way back to it stays here until
          // the step is done or the user says "skip" on the Setup page.
          if (h != null && !h.needsPanel && !searching && selected.isEmpty && h.setupLeft(tested: h.tested || model.recordings.isNotEmpty) > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: SetupReminder(next: !h.keepSettled ? l.nextKeepTitle : (h.textSettled ? l.s9Title : l.s8Title), onOpen: openConnect),
              ),
            ),
          // The update code, for somebody who has none yet. After the setup, and never beside its reminder.
          if (UpdateScope.codesOf(context) case final codes?
              when codes.reminds && h != null && !h.settingUp && !h.needsPanel && !searching && selected.isEmpty && h.setupLeft(tested: h.tested || model.recordings.isNotEmpty) == 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: UpdateCodeReminder(
                  onEnter: () => askUpdateCode(context, codes, UpdateScope.of(context)),
                  onClose: () async {
                    await codes.closeHint();
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ),
          if (searching)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: TextField(
                  controller: searchCtl,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  style: Theme.of(context).textTheme.bodyLarge,
                  // A plain field: it tells a screen reader what it is for by its hint.
                  decoration: searchLook(scheme, Theme.of(context).textTheme).copyWith(
                    hintText: model.texts.containsValue('ok') ? l.searchHintText : l.searchHint,
                    prefixIcon: const Padding(padding: EdgeInsets.only(left: 16, right: 10), child: Icon(Icons.search_rounded)),
                    suffixIcon: query.isEmpty
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: IconButton(
                              tooltip: l.searchClear,
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                searchCtl.clear();
                                search('');
                              },
                            ),
                          ),
                  ),
                  onChanged: search,
                ),
              ),
            ),
          if (model.recordings.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DirectionChips(value: direction, onChanged: (v) => narrow(() => direction = v)),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: starredOnly ? l.showAll : l.showStarred,
                      isSelected: starredOnly,
                      icon: const Icon(Icons.star_outline_rounded),
                      selectedIcon: Icon(Icons.star_rounded, color: scheme.onSurface),
                      onPressed: () => narrow(() => starredOnly = !starredOnly),
                    ),
                  ],
                ),
              ),
            ),
        ];

        if (!model.loaded) {
          slivers.add(const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator())));
        } else if (items.isEmpty) {
          final words = query.trim().isNotEmpty;
          slivers.add(
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(
                why: model.recordings.isEmpty
                    ? Why.none
                    : words || (starredOnly && direction != Direction.all)
                    ? Why.noMatch
                    : starredOnly
                    ? Why.noStars
                    : Why.noDirection,
                direction: direction,
                words: model.texts.containsValue('ok'),
                health: h,
                onShowAll: showAll,
              ),
            ),
          );
        } else {
          // A day heading or a recording. Rows are built as they scroll into view, so a long
          // list costs no more than a short one.
          final entries = <Object>[];
          String? lastDay;
          for (final r in items) {
            final day = dayLabel(r.start, l);
            if (day != lastDay) {
              lastDay = day;
              entries.add(day);
            }
            entries.add(r);
          }
          slivers.add(
            SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                if (e is String) {
                  return Heading(e, padding: const EdgeInsets.fromLTRB(20, 16, 20, 5));
                }
                final r = e as Recording;
                return _Tile(
                  key: ValueKey(r.key),
                  r: r,
                  active: current?.key == r.key,
                  player: player,
                  selecting: selected.isNotEmpty,
                  selected: selected.contains(r.key),
                  onLongPress: () => toggle(r),
                  onTap: () => selected.isEmpty ? play(r) : toggle(r),
                  onStar: () => toggleStar(r),
                  onDelete: () => remove(r),
                  onShare: () => SharePlus.instance.share(ShareParams(files: [XFile(r.path)])),
                  onCopy: r.number.isEmpty ? null : () => copyNumber(r),
                  onCall: r.number.isEmpty ? null : () => dial(r),
                  hasText: model.texts[r.key] == 'ok',
                  topic: model.topics[r.key] ?? '',
                  busy: h == null ? null : rowBusy(h, r.key, l),
                  fresh: h != null && h.fresh.contains(r.key) && model.texts[r.key] == 'ok',
                  hits: query.trim().isEmpty ? const [] : (hits[r.key] ?? const []),
                  query: query,
                  onText: () => openCall(r),
                  onHit: (line) => openCall(r, at: line.at),
                );
              },
            ),
          );
          slivers.add(SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)));
        }

        final selection = selected.isEmpty
            ? null
            : PageBar(
                color: scheme.secondaryContainer,
                leading: IconButton(tooltip: l.close, icon: const Icon(Icons.close_rounded), onPressed: () => setState(selected.clear)),
                title: Text(l.selectedCount(picked.length)),
                actions: [
                  // The same words and icons as in the menu of one recording.
                  if (picked.every((r) => r.star))
                    IconButton(tooltip: l.menuUnstar, icon: const Icon(Icons.star_outline_rounded), onPressed: starPicked)
                  else
                    IconButton(tooltip: l.menuStar, icon: const Icon(Icons.star_rounded), onPressed: starPicked),
                  IconButton(tooltip: l.menuShare, icon: const Icon(Icons.share_rounded), onPressed: sharePicked),
                  IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline_rounded), onPressed: removePicked),
                  const SizedBox(width: 4),
                ],
              );

        return PopScope(
          // Back undoes the last thing opened on this page: the selection, the player, the
          // search. Only when none of them is there does it leave the app.
          canPop: selected.isEmpty && current == null && !searching,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (selected.isNotEmpty) {
              setState(selected.clear);
            } else if (current != null) {
              closePlayer();
            } else {
              closeSearch();
            }
          },
          child: Scaffold(
            appBar:
                selection ??
                PageBar(
                  title: const Text('Call Recorder'),
                  actions: [
                    if (h != null) StatusButton(health: h, onOpen: openSetup),
                    IconButton(
                      tooltip: searching ? l.searchClose : l.search,
                      icon: Icon(searching ? Icons.search_off_rounded : Icons.search_rounded),
                      onPressed: () => searching ? closeSearch() : setState(() => searching = true),
                    ),
                    IconButton(tooltip: l.settings, icon: const Icon(Icons.settings_outlined), onPressed: openSettings),
                    const SizedBox(width: 4),
                  ],
                ),
            body: PageBody(
              child: RefreshIndicator(
                onRefresh: model.refresh,
                child: CustomScrollView(slivers: slivers),
              ),
            ),
            bottomNavigationBar: current == null
                ? null
                : RiseIn(
                    child: PlayerBar(player: player, recording: current!, onClose: closePlayer, onOpen: () => openCall(current!)),
                  ),
          ),
        );
      },
    );
  }
}

/// Whether sound is coming out. The player goes on calling itself "playing" after the end of
/// a recording.
bool sounding(PlayerState? s) => s != null && s.playing && s.processingState != ProcessingState.completed;

/// Plays or pauses; a recording that has come to its end plays again from the start.
Future<void> playOrPause(AudioPlayer p) async {
  if (sounding(p.playerState)) return p.pause();
  if (p.processingState == ProcessingState.completed) await p.seek(Duration.zero);
  await p.play();
}

/// All, Incoming and Outgoing as three chips. The two directions carry the dot of their tone,
/// so the chips are also the key to the colours of the list.
class DirectionChips extends StatelessWidget {
  const DirectionChips({super.key, required this.value, required this.onChanged});
  final Direction value;
  final ValueChanged<Direction> onChanged;

  static const _gap = 6.0, _side = 14.0, _dot = 9.0, _dotGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final look = Look.of(context);
    final style = Theme.of(context).textTheme.labelLarge;
    final chips = [
      (Direction.all, l.filterAll, null),
      (Direction.incoming, l.filterIncoming, look.incoming.strong),
      (Direction.outgoing, l.filterOutgoing, look.outgoing.strong),
    ];
    double wide(String text) {
      final p = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final w = p.width;
      p.dispose();
      return w.ceilToDouble();
    }

    return LayoutBuilder(
      builder: (context, box) {
        // The three labels have one size. Where they do not fit side by side they get
        // smaller together; the chips stay large enough for a finger.
        final labels = [for (final c in chips) wide(c.$2)];
        // The sides, the dots, the gaps, and the outline of the two chips that are not chosen.
        final around = 6 * _side + 2 * (_dot + _dotGap) + 2 * _gap + 4;
        final room = box.maxWidth - around, sum = labels.reduce((a, b) => a + b);
        var fit = (room / sum).clamp(0.1, 1.0);
        // "All" is a short word: its chip stays 48 wide, and the other two share the rest.
        const least = 48 - 2 * _side;
        if (labels.first * fit < least) fit = min(fit, (room - least) / (sum - labels.first)).clamp(0.1, 1.0);
        return Row(
          children: [
            for (final (i, (d, label, dot)) in chips.indexed) ...[
              if (i > 0) const SizedBox(width: _gap),
              _Chip(label: label, width: labels[i] * fit, dot: dot, selected: value == d, onTap: () => onChanged(d)),
            ],
          ],
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.width, required this.selected, required this.onTap, this.dot});
  final String label;

  /// The room for the label: its own width, or less when the three do not fit.
  final double width;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        // The chip is 40 high to the eye and 48 to the finger.
        child: SizedBox(
          height: 48,
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: moving(context, 150),
              height: 40,
              constraints: const BoxConstraints(minWidth: 48),
              padding: const EdgeInsets.symmetric(horizontal: DirectionChips._side),
              decoration: ShapeDecoration(
                color: selected ? scheme.primary : scheme.surfaceContainerLow,
                shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: scheme.outlineVariant)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (dot != null) ...[
                    Container(
                      width: DirectionChips._dot,
                      height: DirectionChips._dot,
                      decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: DirectionChips._dotGap),
                  ],
                  SizedBox(
                    width: width,
                    child: AnimatedDefaultTextStyle(
                      duration: moving(context, 150),
                      style: tt.labelLarge!.copyWith(color: selected ? scheme.onPrimary : scheme.onSurface),
                      child: OneLine(label),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Why the list is empty: there is nothing yet, or what is there does not fit what is asked for.
enum Why { none, noMatch, noStars, noDirection }

class _Empty extends StatelessWidget {
  const _Empty({required this.why, required this.direction, required this.words, required this.health, required this.onShowAll});
  final Why why;
  final Direction direction;

  /// Words from the calls can be searched too.
  final bool words;
  final Health? health;

  /// Takes the filters and the search away.
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    // Before the setup nothing can be recorded, and file access is granted by the setup itself.
    final notSetUp = health != null && !health!.helperUp && !health!.paired;
    final noAccess = !notSetUp && health != null && health!.perms['allFiles'] != true;
    final (IconData icon, String title, String hint) = switch (why) {
      Why.none => (Icons.graphic_eq_rounded, l.emptyNone, notSetUp ? l.emptySetupHint : (noAccess ? l.emptyNoAccessHint : l.emptyHint)),
      Why.noMatch => (Icons.search_off_rounded, l.emptyNoMatch, words ? l.emptyNoMatchHintText : l.emptyNoMatchHint),
      Why.noStars => (Icons.star_outline_rounded, l.emptyStarred, l.emptyStarredHint),
      Why.noDirection => (
        direction == Direction.incoming ? Icons.call_received_rounded : Icons.call_made_rounded,
        direction == Direction.incoming ? l.emptyIncoming : l.emptyOutgoing,
        l.emptyDirectionHint,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (why == Why.none)
            TwoVoices(first: Look.of(context).incoming.strong, second: Look.of(context).outgoing.strong)
          else
            Icon(icon, size: 56, color: scheme.outline),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          // The way out of an empty list is right under the reason for it.
          if (why != Why.none) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onShowAll, child: Text(l.showAll)),
          ] else if (noAccess) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Api.fix('allFiles'), child: Text(l.allow)),
          ],
        ],
      ),
    );
  }
}

/// Brings up the phone's own dialler with the number of [r], and says so when there is none.
Future<void> dialNumber(BuildContext context, Recording r) async {
  var opened = false;
  try {
    opened = await Api.dial(r.number);
  } catch (_) {}
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L.of(context).dialFailed)));
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.r,
    required this.active,
    required this.player,
    required this.selecting,
    required this.selected,
    required this.onLongPress,
    required this.onTap,
    required this.onStar,
    required this.onDelete,
    required this.onShare,
    required this.onCopy,
    required this.onCall,
    this.hasText = false,
    this.topic = '',
    this.busy,
    this.fresh = false,
    this.hits = const [],
    this.query = '',
    this.onText,
    this.onHit,
  });
  final Recording r;
  final bool active;

  /// The call has a transcript; [busy] is what the phone is doing with the call now.
  final bool hasText;
  final RowBusy? busy;

  /// Its text is ready and has not been looked at yet.
  final bool fresh;

  /// What the call was about, from its notes; empty when it has none.
  final String topic;

  /// The lines of the transcript that hold the words searched for.
  final List<TextLine> hits;
  final String query;
  final VoidCallback? onText;
  final ValueChanged<TextLine>? onHit;

  /// [selecting] is true while any recording is ticked; [selected] when this one is.
  final bool selecting, selected;
  final AudioPlayer player;
  final VoidCallback onTap, onLongPress, onStar, onDelete, onShare;

  /// Null when the number of the call is not known.
  final VoidCallback? onCopy, onCall;

  /// Where the text of a row begins: after the round mark.
  static const _textAt = 38.0 + 12;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    final look = Look.of(context);
    // The colour of the row is the direction of the call: cool came in, warm went out.
    final tone = look.tone(r);
    final dirIcon = r.incoming ? Icons.call_received_rounded : (r.outgoing ? Icons.call_made_rounded : Icons.call_rounded);
    final soft = tt.bodySmall?.copyWith(color: scheme.onSurface.withValues(alpha: 0.74), fontFeatures: const [FontFeature.tabularFigures()]);
    final ready = fresh && busy == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 3, 12, 3),
      child: Material(
        color: tone.tint,
        // The row being played is outlined in its own tone, a ticked row in ink.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rowRadius),
          side: selected
              ? BorderSide(color: scheme.onSurface, width: 2.5)
              : active
              ? BorderSide(color: tone.strong, width: 2.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The whole row takes the tap, the lines under the name as well.
            InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: Semantics(
                selected: selected,
                // What the two gestures do, for someone who hears the row.
                onTapHint: selecting ? null : (active ? null : l.play),
                onLongPressHint: selecting ? null : l.semSelect,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 11, 0, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Mark(
                            color: selected ? scheme.onSurface : tone.strong,
                            on: selected ? scheme.surface : look.on,
                            child: selected
                                ? const Icon(Icons.check_rounded)
                                : active
                                ? StreamBuilder<PlayerState>(
                                    stream: player.playerStateStream,
                                    builder: (_, s) => Icon(sounding(s.data) ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                  )
                                : Icon(dirIcon, semanticLabel: r.incoming ? l.semIncoming : (r.outgoing ? l.semOutgoing : null)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(r.titleOr(l.unknownNumber), maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
                                    ),
                                    StarMark(on: r.star, color: tone.strong, label: l.semStarred),
                                  ],
                                ),
                                // The number is shown whole: where it does not fit beside the time it
                                // takes the next line. On a tinted row the second line is the ink
                                // itself, thinned: a grey would go muddy.
                                Wrap(
                                  spacing: 12,
                                  children: [
                                    Text([timeLabel(context, r.start), if (r.duration > Duration.zero) clock(r.duration)].join('  ·  '), style: soft),
                                    if (r.name.isNotEmpty && r.number.isNotEmpty) Text(r.number, maxLines: 1, overflow: TextOverflow.ellipsis, style: soft),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // The call has been written down: the mark opens its page.
                          if (hasText && !selecting)
                            IconButton(
                              tooltip: l.textTitle,
                              // The dot is on the button that opens what is new.
                              icon: Badge(
                                isLabelVisible: ready,
                                smallSize: 10,
                                backgroundColor: tone.strong,
                                child: Icon(Icons.notes_rounded, color: scheme.onSurface),
                              ),
                              onPressed: onText,
                            ),
                          // While several are being ticked, the actions are in the bar at the top.
                          if (selecting)
                            const SizedBox(width: 48, height: 48)
                          else
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert_rounded, color: scheme.onSurface),
                              onSelected: (v) => switch (v) {
                                'star' => onStar(),
                                'share' => onShare(),
                                'copy' => onCopy?.call(),
                                'call' => onCall?.call(),
                                _ => onDelete(),
                              },
                              itemBuilder: (_) => [
                                if (onCall != null) PopupMenuItem(value: 'call', child: _MenuRow(Icons.call_rounded, l.menuCall)),
                                PopupMenuItem(
                                  value: 'star',
                                  child: _MenuRow(r.star ? Icons.star_outline_rounded : Icons.star_rounded, r.star ? l.menuUnstar : l.menuStar),
                                ),
                                if (onCopy != null) PopupMenuItem(value: 'copy', child: _MenuRow(Icons.copy_rounded, l.menuCopy)),
                                PopupMenuItem(value: 'share', child: _MenuRow(Icons.share_rounded, l.menuShare)),
                                PopupMenuItem(value: 'delete', child: _MenuRow(Icons.delete_outline_rounded, l.delete)),
                              ],
                            ),
                        ],
                      ),
                      // The topic takes the place of the progress when a call has been written down.
                      Grow(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (topic.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(_textAt, 1, 14, 2),
                                child: Text(
                                  topic,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.bodyMedium?.copyWith(color: scheme.onSurface),
                                ),
                              ),
                            if (busy != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(_textAt, 4, 14, 4),
                                // The bar goes under the words: beside them it cut off the number.
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(busy!.label(l), style: soft),
                                    const SizedBox(height: 5),
                                    CallProgress(busy!, color: tone.strong),
                                  ],
                                ),
                              )
                            // Where the progress was: it is done, until the page of the call has been opened.
                            else if (ready)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(_textAt, 4, 14, 4),
                                child: Row(
                                  children: [
                                    Icon(Icons.check_circle_rounded, size: 18, color: tone.strong),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(topic.isEmpty ? l.readyText : l.readyBoth, style: tt.labelLarge?.copyWith(color: tone.strong)),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hits.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 14, 8),
                child: Column(
                  children: [
                    // What was said: tapping a line opens the call at that moment.
                    for (final hit in hits)
                      InkWell(
                        onTap: onHit == null ? null : () => onHit!(hit),
                        borderRadius: BorderRadius.circular(8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 44,
                                  child: Text(
                                    clock(hit.at),
                                    style: soft?.copyWith(color: tone.strong, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      children: markWords(
                                        hit.text,
                                        query,
                                        TextStyle(backgroundColor: tone.strong, color: look.on, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.bodyMedium?.copyWith(color: scheme.onSurface),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20),
      const SizedBox(width: 14),
      // With large text a long entry goes on in a second line.
      Flexible(child: Text(label)),
    ],
  );
}

class PlayerBar extends StatefulWidget {
  const PlayerBar({super.key, required this.player, required this.recording, required this.onClose, this.onOpen});
  final AudioPlayer player;
  final Recording recording;

  /// Null when the player is the top of the call's own page: there it has no close button
  /// and takes its colour and its corners from the page.
  final VoidCallback? onClose;

  /// Opens the page of the call, with its transcript.
  final VoidCallback? onOpen;

  @override
  State<PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends State<PlayerBar> {
  double? dragging;
  var steady = SteadyPosition();
  StreamSubscription<bool>? _playing;

  AudioPlayer get p => widget.player;

  @override
  void initState() {
    super.initState();
    var was = p.playing;
    _playing = p.playingStream.listen((on) {
      if (on && !was) steady.started(p.playbackEvent.updatePosition, DateTime.now());
      was = on;
    });
  }

  @override
  void dispose() {
    _playing?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(PlayerBar old) {
    super.didUpdateWidget(old);
    if (old.recording.key != widget.recording.key) {
      dragging = null;
      steady = SteadyPosition();
    }
  }

  void skip(int seconds) {
    final total = p.duration ?? widget.recording.duration;
    var t = p.position + Duration(seconds: seconds);
    if (t < Duration.zero) t = Duration.zero;
    if (t > total) t = total;
    p.seek(t);
  }

  void cycleSpeed() => p.setSpeed(switch (p.speed) {
    1 => 1.5,
    1.5 => 2,
    _ => 1,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    final r = widget.recording;
    // A phone on its side has little height: there the player is one row, so that the list
    // keeps most of the screen.
    final compact = MediaQuery.sizeOf(context).height < 480;
    // The player is a block in the strong colour of the call it plays.
    final look = Look.of(context);
    final bg = look.tone(r).strong;
    final fg = look.on;
    final times = tt.labelMedium?.copyWith(color: fg, fontFeatures: const [FontFeature.tabularFigures()]);

    final title = Text(
      r.titleOr(l.unknownNumber),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (compact ? tt.titleMedium : tt.titleLarge)?.copyWith(color: fg),
    );
    final embedded = widget.onClose == null;
    final close = embedded
        ? const SizedBox(width: 8)
        : IconButton(tooltip: l.close, color: fg, icon: const Icon(Icons.close_rounded), onPressed: widget.onClose);
    final open = widget.onOpen == null
        ? const SizedBox.shrink()
        : IconButton(tooltip: l.textTitle, color: fg, icon: const Icon(Icons.notes_rounded), onPressed: widget.onOpen);
    final back = IconButton(tooltip: l.back10, color: fg, iconSize: compact ? 26 : 32, icon: const Icon(Icons.replay_10_rounded), onPressed: () => skip(-10));
    final forward = IconButton(
      tooltip: l.forward10,
      color: fg,
      iconSize: compact ? 26 : 32,
      icon: const Icon(Icons.forward_10_rounded),
      onPressed: () => skip(10),
    );
    final speedButton = SizedBox(
      width: 56,
      child: Tooltip(
        message: l.playbackSpeed,
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: fg),
          onPressed: cycleSpeed,
          // Asked of the player: it keeps its speed when this bar is closed or the page of the call opens.
          child: StreamBuilder<double>(
            stream: p.speedStream,
            initialData: p.speed,
            builder: (_, s) => Text('${s.data == s.data!.roundToDouble() ? s.data!.toInt() : s.data}×'),
          ),
        ),
      ),
    );
    final playPause = StreamBuilder<PlayerState>(
      stream: p.playerStateStream,
      builder: (context, snap) {
        final playing = sounding(snap.data);
        return IconButton.filled(
          tooltip: playing ? l.pause : l.play,
          iconSize: compact ? 28 : 36,
          padding: EdgeInsets.all(compact ? 8 : 13),
          style: IconButton.styleFrom(backgroundColor: fg, foregroundColor: bg),
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          onPressed: () => playOrPause(p),
        );
      },
    );
    final seek = StreamBuilder<Duration>(
      stream: p.positionStream,
      builder: (context, snap) {
        final total = p.duration ?? r.duration;
        final max = total.inMilliseconds.toDouble().clamp(1.0, double.infinity);
        final counted = steady.next(snap.data ?? Duration.zero, p.playbackEvent.updatePosition, DateTime.now());
        final pos = (dragging ?? counted.inMilliseconds.toDouble()).clamp(0.0, max);
        final slider = SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            activeTrackColor: fg,
            thumbColor: fg,
            inactiveTrackColor: fg.withValues(alpha: 0.32),
            overlayColor: fg.withValues(alpha: 0.16),
            // The bar is thin, the area that takes a finger is 48 high.
            padding: const EdgeInsets.symmetric(vertical: 17),
          ),
          child: Slider(
            value: pos,
            max: max,
            // Read out as a time, not as a percentage.
            semanticFormatterCallback: (v) => clock(Duration(milliseconds: v.round())),
            onChanged: (v) => setState(() => dragging = v),
            onChangeEnd: (v) {
              p.seek(Duration(milliseconds: v.round()));
              setState(() => dragging = null);
            },
          ),
        );
        final at = Text(clock(Duration(milliseconds: pos.round())), style: times);
        final end = Text(clock(total), style: times);
        if (compact) {
          return Row(
            children: [
              at,
              const SizedBox(width: 10),
              Expanded(child: slider),
              const SizedBox(width: 10),
              end,
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Column(
            children: [
              slider,
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [at, end]),
            ],
          ),
        );
      },
    );

    return Material(
      color: embedded ? Colors.transparent : bg,
      borderRadius: embedded ? null : const BorderRadius.vertical(top: Radius.circular(panelRadius)),
      child: SafeArea(
        top: false,
        bottom: !embedded,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: contentWidth),
            child: compact
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 2),
                    child: Row(
                      children: [
                        playPause,
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [title, seek]),
                        ),
                        const SizedBox(width: 4),
                        back,
                        forward,
                        speedButton,
                        open,
                        close,
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 8, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  title,
                                  Wrap(
                                    spacing: 12,
                                    children: [
                                      Text('${dayLabel(r.start, l)}, ${timeLabel(context, r.start)}', style: tt.bodyMedium?.copyWith(color: fg)),
                                      if (r.name.isNotEmpty && r.number.isNotEmpty) Text(r.number, style: tt.bodyMedium?.copyWith(color: fg)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            open,
                            close,
                          ],
                        ),
                        seek,
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [const SizedBox(width: 56), back, playPause, forward, speedButton],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// On the main screen while a step of the setup is still open: what is left, and the way to it.
class SetupReminder extends StatelessWidget {
  const SetupReminder({super.key, required this.next, required this.onOpen});

  /// The title of the step to do next.
  final String next;
  final VoidCallback onOpen;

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
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.setupUnfinished, style: tt.titleMedium),
            const SizedBox(height: 2),
            Text(next, style: tt.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 10),
            FilledButton(onPressed: onOpen, child: Text(l.setupContinue)),
          ],
        ),
      ),
    );
  }
}
