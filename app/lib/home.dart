import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import 'api.dart';
import 'settings.dart';
import 'setup.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.model});
  final AppModel model;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final player = AudioPlayer();
  final searchCtl = TextEditingController();
  Recording? current;
  bool searching = false;
  bool starredOnly = false;
  String query = '';

  AppModel get model => widget.model;

  @override
  void dispose() {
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open this recording')));
      setState(() => current = null);
    }
  }

  Future<void> closePlayer() async {
    await player.stop();
    setState(() => current = null);
  }

  Future<void> remove(Recording r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete recording?'),
        content: Text('${r.title} · ${dayLabel(r.start)} ${timeLabel(r.start)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton.tonal(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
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

  void openSetup() => Navigator.push(context, MaterialPageRoute(builder: (_) => SetupPage(model: model)));
  void openSettings() => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(model: model)));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final h = model.health;
        final q = query.trim().toLowerCase();
        final items = model.recordings.where((r) {
          if (starredOnly && !r.star) return false;
          if (q.isEmpty) return true;
          return r.name.toLowerCase().contains(q) || r.number.replaceAll(' ', '').contains(q.replaceAll(' ', ''));
        }).toList();

        final slivers = <Widget>[
          if (h != null) SliverToBoxAdapter(child: StatusCard(health: h, onOpen: openSetup, onChanged: model.refresh)),
          if (searching)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: SearchBar(
                  controller: searchCtl,
                  autoFocus: true,
                  elevation: const WidgetStatePropertyAll(0),
                  hintText: 'Name or number',
                  leading: const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.search)),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
            ),
          if (model.recordings.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    Text('Recordings', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text('${items.length}', style: TextStyle(color: scheme.onSurfaceVariant)),
                    const Spacer(),
                    FilterChip(
                      label: const Text('Starred'),
                      avatar: Icon(starredOnly ? Icons.star_rounded : Icons.star_outline_rounded, size: 18),
                      showCheckmark: false,
                      selected: starredOnly,
                      onSelected: (v) => setState(() => starredOnly = v),
                    ),
                  ],
                ),
              ),
            ),
        ];

        if (!model.loaded) {
          slivers.add(const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator())));
        } else if (items.isEmpty) {
          slivers.add(SliverFillRemaining(hasScrollBody: false, child: _Empty(filtered: model.recordings.isNotEmpty, health: h)));
        } else {
          String? lastDay;
          final children = <Widget>[];
          for (final r in items) {
            final day = dayLabel(r.start);
            if (day != lastDay) {
              lastDay = day;
              children.add(Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: Text(day, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.primary)),
              ));
            }
            children.add(_Tile(
              r: r,
              active: current?.key == r.key,
              player: player,
              onTap: () => play(r),
              onStar: () => toggleStar(r),
              onDelete: () => remove(r),
              onShare: () => SharePlus.instance.share(ShareParams(files: [XFile(r.path)])),
            ));
          }
          children.add(const SizedBox(height: 24));
          slivers.add(SliverList(delegate: SliverChildListDelegate(children)));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Call Recorder'),
            actions: [
              IconButton(
                tooltip: 'Search',
                icon: Icon(searching ? Icons.search_off_rounded : Icons.search_rounded),
                onPressed: () => setState(() {
                  searching = !searching;
                  if (!searching) {
                    query = '';
                    searchCtl.clear();
                  }
                }),
              ),
              IconButton(tooltip: 'Settings', icon: const Icon(Icons.settings_outlined), onPressed: openSettings),
              const SizedBox(width: 4),
            ],
          ),
          body: RefreshIndicator(onRefresh: model.refresh, child: CustomScrollView(slivers: slivers)),
          bottomNavigationBar: current == null ? null : PlayerBar(player: player, recording: current!, onClose: closePlayer),
        );
      },
    );
  }
}

class StatusCard extends StatelessWidget {
  const StatusCard({super.key, required this.health, required this.onOpen, required this.onChanged});
  final Health health;
  final VoidCallback onOpen;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final h = health;
    late Color bg, fg;
    late IconData icon;
    late String title, detail;
    Widget? action;
    bool pulse = false;

    if (!h.enabled) {
      bg = scheme.surfaceContainerHigh;
      fg = scheme.onSurface;
      icon = Icons.pause_circle_outline_rounded;
      title = 'Recording is off';
      detail = 'Calls are not being recorded.';
      action = FilledButton(
        onPressed: () async {
          await Api.setPref('enabled', true);
          await onChanged();
        },
        child: const Text('Turn on'),
      );
    } else if (h.inCall && h.recordingHealthy) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.fiber_manual_record_rounded;
      pulse = true;
      title = 'Recording · ${clock(h.recorded)}';
      detail = h.session['bothSides'] == true ? 'Both sides are being captured.' : 'Audio is arriving from the call.';
    } else if (h.inCall && h.armed && h.recorded.inSeconds < 4 && h.session['hadAudio'] != true) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.fiber_manual_record_rounded;
      title = 'Starting to record…';
      detail = 'Waiting for audio from the call.';
    } else if (h.inCall) {
      bg = scheme.error;
      fg = scheme.onError;
      icon = Icons.warning_amber_rounded;
      title = 'This call is NOT being recorded';
      detail = h.armed ? 'No audio is arriving from the call.' : '${h.title}. ${h.detail}';
    } else if (h.armed) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
      icon = Icons.verified_user_rounded;
      title = 'Ready to record';
      detail = 'Every call is recorded automatically.';
    } else if (h.code == 'helper_down' || h.code == 'checking') {
      bg = scheme.surfaceContainerHigh;
      fg = scheme.onSurface;
      icon = Icons.hourglass_top_rounded;
      title = h.title;
      detail = h.detail;
    } else {
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
      icon = Icons.warning_amber_rounded;
      title = 'Not recording';
      detail = '${h.title}. ${h.detail}';
      final (label, what) = switch (h.code) {
        'shizuku_stopped' => ('Open Shizuku', 'shizukuOpen'),
        'shizuku_permission' => ('Allow', 'shizukuPermission'),
        _ => ('Fix', ''),
      };
      action = FilledButton(
        style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
        onPressed: what.isEmpty ? onOpen : () => Api.fix(what),
        child: Text(label),
      );
    }

    final extras = h.missingExtras.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    pulse ? _Pulse(child: Icon(icon, color: const Color(0xFFE5484D), size: 30)) : Icon(icon, color: fg, size: 30),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: TextStyle(fontSize: 20, height: 1.2, fontWeight: FontWeight.w600, color: fg)),
                          const SizedBox(height: 4),
                          Text(detail, style: TextStyle(fontSize: 14, height: 1.35, color: fg.withValues(alpha: 0.85))),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: fg.withValues(alpha: 0.6)),
                  ],
                ),
                if (action != null) ...[const SizedBox(height: 14), Padding(padding: const EdgeInsets.only(left: 44), child: action)],
                if (extras > 0 && h.armed && !h.inCall) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
                    child: Text(
                      extras == 1 ? '1 permission left to finish setup' : '$extras permissions left to finish setup',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: Tween(begin: 1.0, end: 0.35).animate(c), child: widget.child);
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filtered, required this.health});
  final bool filtered;
  final Health? health;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final noAccess = health != null && health!.perms['allFiles'] != true;
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(filtered ? Icons.search_off_rounded : Icons.graphic_eq_rounded, size: 56, color: scheme.outline),
          const SizedBox(height: 16),
          Text(
            filtered ? 'Nothing matches' : 'No recordings yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Try a different name or number.'
                : noAccess
                    ? 'Allow file access in setup so recordings can be shown here.'
                    : 'Your calls will appear here after you hang up.',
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
    required this.r,
    required this.active,
    required this.player,
    required this.onTap,
    required this.onStar,
    required this.onDelete,
    required this.onShare,
  });
  final Recording r;
  final bool active;
  final AudioPlayer player;
  final VoidCallback onTap, onStar, onDelete, onShare;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dirIcon = r.incoming ? Icons.call_received_rounded : (r.outgoing ? Icons.call_made_rounded : Icons.call_rounded);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        color: active ? scheme.secondaryContainer.withValues(alpha: 0.6) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 4),
          onTap: onTap,
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: active ? scheme.primary : scheme.surfaceContainerHighest,
            foregroundColor: active ? scheme.onPrimary : scheme.onSurfaceVariant,
            child: active
                ? StreamBuilder<bool>(
                    stream: player.playingStream,
                    builder: (_, s) => Icon(s.data == true ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  )
                : Icon(dirIcon, size: 20),
          ),
          title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500)),
          subtitle: Text(
            [
              timeLabel(r.start),
              if (r.duration > Duration.zero) clock(r.duration),
              if (r.name.isNotEmpty && r.number.isNotEmpty) r.number,
            ].join('  ·  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (r.star) Icon(Icons.star_rounded, size: 20, color: scheme.tertiary),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: scheme.onSurfaceVariant),
                onSelected: (v) => switch (v) { 'star' => onStar(), 'share' => onShare(), _ => onDelete() },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'star', child: _MenuRow(r.star ? Icons.star_outline_rounded : Icons.star_rounded, r.star ? 'Remove star' : 'Star')),
                  const PopupMenuItem(value: 'share', child: _MenuRow(Icons.ios_share_rounded, 'Share')),
                  const PopupMenuItem(value: 'delete', child: _MenuRow(Icons.delete_outline_rounded, 'Delete')),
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
    setState(() => speed = switch (speed) { 1 => 1.5, 1.5 => 2, _ => 1 });
    p.setSpeed(speed);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final r = widget.recording;
    return Material(
      color: scheme.surfaceContainer,
      elevation: 3,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        top: false,
        child: Padding(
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
                        Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        Text('${dayLabel(r.start)}, ${timeLabel(r.start)}', style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'Close', icon: const Icon(Icons.close_rounded), onPressed: widget.onClose),
                ],
              ),
              StreamBuilder<Duration>(
                stream: p.positionStream,
                builder: (context, snap) {
                  final total = p.duration ?? r.duration;
                  final max = total.inMilliseconds.toDouble().clamp(1.0, double.infinity);
                  final pos = (dragging ?? (snap.data ?? Duration.zero).inMilliseconds.toDouble()).clamp(0.0, max);
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: Slider(
                            value: pos,
                            max: max,
                            onChanged: (v) => setState(() => dragging = v),
                            onChangeEnd: (v) {
                              p.seek(Duration(milliseconds: v.round()));
                              setState(() => dragging = null);
                            },
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(clock(Duration(milliseconds: pos.round())), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                            Text(clock(total), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 56),
                    IconButton(tooltip: 'Back 10 seconds', iconSize: 30, icon: const Icon(Icons.replay_10_rounded), onPressed: () => skip(-10)),
                    StreamBuilder<PlayerState>(
                      stream: p.playerStateStream,
                      builder: (context, snap) {
                        final done = snap.data?.processingState == ProcessingState.completed;
                        final playing = (snap.data?.playing ?? false) && !done;
                        return IconButton.filled(
                          iconSize: 34,
                          padding: const EdgeInsets.all(12),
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
                    ),
                    IconButton(tooltip: 'Forward 10 seconds', iconSize: 30, icon: const Icon(Icons.forward_10_rounded), onPressed: () => skip(10)),
                    SizedBox(
                      width: 56,
                      child: TextButton(
                        onPressed: cycleSpeed,
                        child: Text('${speed == speed.roundToDouble() ? speed.toInt() : speed}×', style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
