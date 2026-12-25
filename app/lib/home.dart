import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'api.dart';
import 'l10n/l.dart';
import 'one_line.dart';
import 'settings.dart';
import 'setup.dart';
import 'status.dart';
import 'status_page.dart';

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

  List<Recording> get picked => model.recordings.where((r) => selected.contains(r.key)).toList();

  void toggle(Recording r) => setState(() => selected.contains(r.key) ? selected.remove(r.key) : selected.add(r.key));

  Future<void> removePicked() async {
    final l = L.of(context);
    final items = picked;
    if (items.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.deleteManyTitle(items.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final r in items) {
      if (current?.key == r.key) await closePlayer();
      await Api.delete(r);
    }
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
    player.dispose();
    searchCtl.dispose();
    super.dispose();
  }

  Future<void> play(Recording r) async {
    if (current?.key == r.key) {
      player.playing ? await player.pause() : await player.play();
      return;
    }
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

  Future<void> closePlayer() async {
    await player.stop();
    setState(() => current = null);
  }

  Future<void> remove(Recording r) async {
    final l = L.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.deleteTitle),
        content: Text('${r.titleOr(l.unknownNumber)} · ${dayLabel(r.start, l)} ${timeLabel(r.start)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          // Not the emphasised button: deleting is the choice that cannot be taken back.
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (current?.key == r.key) await closePlayer();
    await Api.delete(r);
    await model.reload();
  }

  Future<void> toggleStar(Recording r) async {
    await Api.star(r, !r.star);
    await model.reload();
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
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final h = model.health;
        final items = filterRecordings(model.recordings, direction: direction, starredOnly: starredOnly, query: query);

        final slivers = <Widget>[
          // Shown only during a call and when calls would not be recorded; otherwise the icon in the bar is enough.
          if (h != null && h.needsPanel)
            SliverToBoxAdapter(
              child: StatusCard(health: h, onOpen: openSetup, onConnect: openConnect, onChanged: model.refresh),
            ),
          if (searching)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: SearchBar(
                  controller: searchCtl,
                  autoFocus: true,
                  elevation: const WidgetStatePropertyAll(0),
                  hintText: l.searchHint,
                  leading: const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.search)),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
            ),
          if (model.recordings.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<Direction>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(value: Direction.all, label: OneLine(l.filterAll)),
                          ButtonSegment(value: Direction.incoming, label: OneLine(l.filterIncoming)),
                          ButtonSegment(value: Direction.outgoing, label: OneLine(l.filterOutgoing)),
                        ],
                        selected: {direction},
                        onSelectionChanged: (v) => setState(() => direction = v.first),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: starredOnly ? l.showAll : l.showStarred,
                      isSelected: starredOnly,
                      icon: const Icon(Icons.star_outline_rounded),
                      selectedIcon: Icon(Icons.star_rounded, color: scheme.tertiary),
                      onPressed: () => setState(() => starredOnly = !starredOnly),
                    ),
                  ],
                ),
              ),
            ),
        ];

        if (!model.loaded) {
          slivers.add(const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator())));
        } else if (items.isEmpty) {
          final onlyDirection = model.recordings.isNotEmpty && !starredOnly && query.trim().isEmpty && direction != Direction.all;
          slivers.add(
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(filtered: model.recordings.isNotEmpty, direction: onlyDirection ? direction : null, health: h),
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
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                    child: Text(e, style: tt.titleSmall?.copyWith(color: scheme.primary)),
                  );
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
                );
              },
            ),
          );
          slivers.add(SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)));
        }

        final selection = selected.isEmpty
            ? null
            : AppBar(
                backgroundColor: scheme.secondaryContainer,
                leading: IconButton(tooltip: l.close, icon: const Icon(Icons.close_rounded), onPressed: () => setState(selected.clear)),
                title: Text(l.selectedCount(picked.length)),
                actions: [
                  IconButton(tooltip: l.menuStar, icon: const Icon(Icons.star_outline_rounded), onPressed: starPicked),
                  IconButton(tooltip: l.menuShare, icon: const Icon(Icons.share_rounded), onPressed: sharePicked),
                  IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline_rounded), onPressed: removePicked),
                  const SizedBox(width: 4),
                ],
              );

        return PopScope(
          // Back leaves the selection first, the app second.
          canPop: selected.isEmpty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(selected.clear);
          },
          child: Scaffold(
            appBar:
                selection ??
                AppBar(
                  title: const Text('Call Recorder'),
                  actions: [
                    if (h != null) StatusButton(health: h, onOpen: openSetup),
                    IconButton(
                      tooltip: l.search,
                      icon: Icon(searching ? Icons.search_off_rounded : Icons.search_rounded),
                      onPressed: () => setState(() {
                        searching = !searching;
                        if (!searching) {
                          query = '';
                          searchCtl.clear();
                        }
                      }),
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
            bottomNavigationBar: current == null ? null : PlayerBar(player: player, recording: current!, onClose: closePlayer),
          ),
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filtered, required this.direction, required this.health});
  final bool filtered;

  /// Set when the list is empty only because of the Incoming / Outgoing choice.
  final Direction? direction;
  final Health? health;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    final noAccess = health != null && health!.perms['allFiles'] != true;
    // Before the setup nothing can be recorded, and file access is granted by the setup itself.
    final notSetUp = health != null && !health!.helperUp && !health!.paired;
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(filtered ? Icons.search_off_rounded : Icons.graphic_eq_rounded, size: 56, color: scheme.outline),
          const SizedBox(height: 16),
          Text(
            direction != null
                ? (direction == Direction.incoming ? l.emptyIncoming : l.emptyOutgoing)
                : filtered
                ? l.emptyNoMatch
                : l.emptyNone,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            direction != null
                ? l.emptyDirectionHint
                : filtered
                ? l.emptyNoMatchHint
                : notSetUp
                ? l.emptySetupHint
                : noAccess
                ? l.emptyNoAccessHint
                : l.emptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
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
  });
  final Recording r;
  final bool active;

  /// [selecting] is true while any recording is ticked; [selected] when this one is.
  final bool selecting, selected;
  final AudioPlayer player;
  final VoidCallback onTap, onLongPress, onStar, onDelete, onShare;

  /// Null when the number of the call is not known.
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    final dirIcon = r.incoming ? Icons.call_received_rounded : (r.outgoing ? Icons.call_made_rounded : Icons.call_rounded);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        color: selected ? scheme.secondaryContainer : (active ? scheme.secondaryContainer.withValues(alpha: 0.6) : Colors.transparent),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 4),
          onTap: onTap,
          onLongPress: onLongPress,
          selected: selected,
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: selected || active ? scheme.primary : scheme.surfaceContainerHighest,
            foregroundColor: selected || active ? scheme.onPrimary : scheme.onSurfaceVariant,
            child: selected
                ? const Icon(Icons.check_rounded)
                : active
                ? StreamBuilder<bool>(stream: player.playingStream, builder: (_, s) => Icon(s.data == true ? Icons.pause_rounded : Icons.play_arrow_rounded))
                : Icon(dirIcon, size: 20, semanticLabel: r.incoming ? l.semIncoming : (r.outgoing ? l.semOutgoing : null)),
          ),
          title: Text(
            r.titleOr(l.unknownNumber),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            [timeLabel(r.start), if (r.duration > Duration.zero) clock(r.duration), if (r.name.isNotEmpty && r.number.isNotEmpty) r.number].join('  ·  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (r.star) Icon(Icons.star_rounded, size: 20, color: scheme.tertiary, semanticLabel: l.semStarred),
              // While several are being ticked, the actions are in the bar at the top.
              if (selecting)
                const SizedBox(width: 48, height: 48)
              else
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, color: scheme.onSurfaceVariant),
                  onSelected: (v) => switch (v) {
                    'star' => onStar(),
                    'share' => onShare(),
                    'copy' => onCopy?.call(),
                    _ => onDelete(),
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'star', child: _MenuRow(r.star ? Icons.star_outline_rounded : Icons.star_rounded, r.star ? l.menuUnstar : l.menuStar)),
                    if (onCopy != null) PopupMenuItem(value: 'copy', child: _MenuRow(Icons.copy_rounded, l.menuCopy)),
                    PopupMenuItem(value: 'share', child: _MenuRow(Icons.share_rounded, l.menuShare)),
                    PopupMenuItem(value: 'delete', child: _MenuRow(Icons.delete_outline_rounded, l.delete)),
                  ],
                ),
            ],
          ),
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
  Widget build(BuildContext context) => Row(children: [Icon(icon, size: 20), const SizedBox(width: 14), Text(label)]);
}

class PlayerBar extends StatefulWidget {
  const PlayerBar({super.key, required this.player, required this.recording, required this.onClose});
  final AudioPlayer player;
  final Recording recording;
  final VoidCallback onClose;

  @override
  State<PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends State<PlayerBar> {
  double? dragging;
  double speed = 1;

  AudioPlayer get p => widget.player;

  @override
  void didUpdateWidget(PlayerBar old) {
    super.didUpdateWidget(old);
    if (old.recording.key != widget.recording.key) dragging = null;
  }

  void skip(int seconds) {
    final total = p.duration ?? widget.recording.duration;
    var t = p.position + Duration(seconds: seconds);
    if (t < Duration.zero) t = Duration.zero;
    if (t > total) t = total;
    p.seek(t);
  }

  void cycleSpeed() {
    setState(
      () => speed = switch (speed) {
        1 => 1.5,
        1.5 => 2,
        _ => 1,
      },
    );
    p.setSpeed(speed);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = L.of(context);
    final r = widget.recording;
    // A phone on its side has little height: there the player is one row, so that the list
    // keeps most of the screen.
    final compact = MediaQuery.sizeOf(context).height < 480;
    final times = tt.labelMedium?.copyWith(color: scheme.onSurfaceVariant);

    final title = Text(
      r.titleOr(l.unknownNumber),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    final close = IconButton(tooltip: l.close, icon: const Icon(Icons.close_rounded), onPressed: widget.onClose);
    final back = IconButton(tooltip: l.back10, iconSize: compact ? 26 : 30, icon: const Icon(Icons.replay_10_rounded), onPressed: () => skip(-10));
    final forward = IconButton(tooltip: l.forward10, iconSize: compact ? 26 : 30, icon: const Icon(Icons.forward_10_rounded), onPressed: () => skip(10));
    final speedButton = SizedBox(
      width: 56,
      child: Tooltip(
        message: l.playbackSpeed,
        child: TextButton(
          onPressed: cycleSpeed,
          child: Text('${speed == speed.roundToDouble() ? speed.toInt() : speed}×', style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
    );
    final playPause = StreamBuilder<PlayerState>(
      stream: p.playerStateStream,
      builder: (context, snap) {
        final done = snap.data?.processingState == ProcessingState.completed;
        final playing = (snap.data?.playing ?? false) && !done;
        return IconButton.filled(
          tooltip: playing ? l.pause : l.play,
          iconSize: compact ? 28 : 34,
          padding: EdgeInsets.all(compact ? 8 : 12),
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          onPressed: () async {
            if (done) {
              await p.seek(Duration.zero);
              await p.play();
            } else {
              playing ? await p.pause() : await p.play();
            }
          },
        );
      },
    );
    final seek = StreamBuilder<Duration>(
      stream: p.positionStream,
      builder: (context, snap) {
        final total = p.duration ?? r.duration;
        final max = total.inMilliseconds.toDouble().clamp(1.0, double.infinity);
        final pos = (dragging ?? (snap.data ?? Duration.zero).inMilliseconds.toDouble()).clamp(0.0, max);
        final slider = SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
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
      color: scheme.surfaceContainer,
      elevation: 3,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        top: false,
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
                                  Text('${dayLabel(r.start, l)}, ${timeLabel(r.start)}', style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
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
