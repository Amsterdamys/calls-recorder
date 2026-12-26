import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:just_audio/just_audio.dart';

import 'home.dart';
import 'l10n/l.dart';
import 'motion.dart';

/// The lines of a transcript, with the one that is being said kept in view.
///
/// The list moves only for somebody who is reading along: as long as the line being said is on
/// the screen, the next one stays there too. Scrolling away by hand, or being at the notes above
/// the text, ends that; then a button at the bottom leads back. With a screen reader on, the
/// list never moves by itself, because it would move under the finger.
class FollowingLines extends StatefulWidget {
  const FollowingLines({
    super.key,
    required this.player,
    required this.lineAt,
    required this.count,
    required this.head,
    required this.line,
    required this.foot,
    required this.onLine,
  });
  final AudioPlayer player;

  /// The line that is said at a moment of the call, or -1 in a silence.
  final int Function(Duration) lineAt;
  final int count;
  final WidgetBuilder head, foot;

  /// Draws line [i]; [now] when it is being said, [tap] for a tap on it.
  final Widget Function(BuildContext context, int i, bool now, VoidCallback tap) line;
  final void Function(int i) onLine;

  @override
  State<FollowingLines> createState() => _FollowingLinesState();
}

class _FollowingLinesState extends State<FollowingLines> {
  final scroll = ScrollController();
  final keys = <int, GlobalKey>{};
  StreamSubscription<int>? _lines;
  StreamSubscription<bool>? _sound;

  /// The line being said now, and the last one that was: they differ in a silence.
  int now = -1, last = -1;
  bool playing = false, following = true;

  /// A finger is moving the list, or it still rolls after one.
  bool hand = false;

  /// Counts the ways to a line, so that a newer one ends the one before it.
  int _way = 0;

  /// The line the list is on its way to.
  int? _goal;

  @override
  void initState() {
    super.initState();
    now = last = widget.lineAt(widget.player.position);
    // Speaks only when the line changes: the sound moves on many times a second.
    _lines = widget.player.positionStream.map((p) => widget.lineAt(p)).distinct().listen(said);
    _sound = widget.player.playerStateStream.map(sounding).distinct().listen((on) {
      if (!mounted) return;
      setState(() => playing = on);
      // The line of this moment: by the next frame the sound may have been moved elsewhere.
      final seen = last;
      if (on) soon(() => keep(seen));
    });
  }

  @override
  void dispose() {
    _lines?.cancel();
    _sound?.cancel();
    scroll.dispose();
    super.dispose();
  }

  /// After the next frame, when everything stands where it will be drawn.
  void soon(VoidCallback act) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) act();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void said(int i) {
    if (!mounted || i == now) return;
    final before = last;
    setState(() {
      now = i;
      if (i >= 0) last = i;
    });
    if (i >= 0) soon(() => keep(before));
  }

  /// Keeps the last line in view for somebody who could see it, or [before], the one before it.
  void keep(int before) {
    if (last < 0 || hand) return;
    // On its way already: what is on the screen meanwhile says nothing about the reader.
    if (_goal != null) {
      if (_goal != last) go(last);
      return;
    }
    if (!following || inPlace(last)) return;
    if (!MediaQuery.accessibleNavigationOf(context) && (onScreen(last) || onScreen(before))) {
      go(last);
    } else {
      setState(() => following = false);
    }
  }

  /// Where line [i] stands in the visible part of the list, or null when it is not built.
  (double, double)? place(int i) {
    final box = keys[i]?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset - scroll.position.pixels;
    return (top, top + box.size.height);
  }

  bool onScreen(int i) {
    final p = place(i);
    return p != null && p.$1 < scroll.position.viewportDimension && p.$2 > 0;
  }

  /// Whole on the screen and not at its lower edge, so that nothing has to move.
  bool inPlace(int i) {
    final p = place(i);
    if (p == null || p.$1 < 0) return false;
    final view = scroll.position.viewportDimension;
    final atEnd = scroll.position.pixels >= scroll.position.maxScrollExtent - 1;
    return p.$2 <= view * (atEnd ? 1 : 0.8) || p.$1 <= view * 0.2;
  }

  /// Brings line [i] near the top. The heights of lines that are not built are not known, so
  /// for a far one the list first goes about there, looks again, and only then settles.
  Future<void> go(int i) async {
    final way = ++_way;
    _goal = i;
    if (!following) setState(() => following = true);
    await _travel(i, way);
    if (way == _way) _goal = null;
  }

  Future<void> _travel(int i, int way) async {
    for (var tries = 0; tries < 40; tries++) {
      if (!mounted || way != _way || !scroll.hasClients) return;
      final at = scroll.position;
      double inside(double v) => v.clamp(at.minScrollExtent, at.maxScrollExtent);
      final p = place(i);
      if (p != null) {
        final to = inside(at.pixels + p.$1 - at.viewportDimension * 0.15);
        final time = moving(context, 320);
        if ((to - at.pixels).abs() < 1) return;
        if (time == Duration.zero) return at.jumpTo(to);
        return at.animateTo(to, duration: time, curve: Curves.easeOutCubic);
      }
      at.jumpTo(inside(at.pixels + guess(i)));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// About how far away line [i] is, from the heights of the lines that are built.
  double guess(int i) {
    final view = scroll.position.viewportDimension;
    final built = [
      for (final k in keys.keys)
        if (place(k) case final p?) (k, p),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    // Only what stands above the lines is there.
    if (built.isEmpty) return view * 0.9;
    final (first, top) = built.first;
    final (end, bottom) = built.last;
    final each = (bottom.$2 - top.$1) / (end - first + 1);
    return i < first ? top.$1 - (first - i) * each : bottom.$2 + (i - end - 1) * each - view / 2;
  }

  bool onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollStartNotification && n.dragDetails != null) {
      hand = true;
      _way++;
      _goal = null;
    } else if (n is ScrollEndNotification && hand) {
      hand = false;
      soon(() {
        if (last >= 0) setState(() => following = inPlace(last));
      });
    }
    return false;
  }

  void tap(int i) {
    // A tap on a line is the wish to hear it and to go on from there.
    following = true;
    last = i;
    widget.onLine(i);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final away = playing && last >= 0 && !following;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: onScroll,
          child: ListView.builder(
            controller: scroll,
            // The end of the list can be scrolled clear of the button.
            padding: EdgeInsets.fromLTRB(12, 4, 12, 72 + bottom),
            itemCount: widget.count + 2,
            itemBuilder: (context, index) {
              if (index == 0) return widget.head(context);
              final i = index - 1;
              if (i == widget.count) return widget.foot(context);
              return KeyedSubtree(key: keys.putIfAbsent(i, GlobalKey.new), child: widget.line(context, i, i == now, () => tap(i)));
            },
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12 + bottom,
          child: Center(
            child: AnimatedSwitcher(
              duration: moving(context, 160),
              child: away
                  ? FilledButton.icon(onPressed: () => go(last), icon: const Icon(Icons.my_location_rounded, size: 18), label: Text(L.of(context).textFollow))
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}
