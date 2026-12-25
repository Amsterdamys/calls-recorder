import 'package:flutter/material.dart';

/// How things move in the app: only where something changes, briefly, and not at all when
/// "Remove animations" is on in the phone's accessibility settings.
const _ease = Cubic(0.16, 1, 0.3, 1);

/// [ms] milliseconds, or none when animations are removed.
Duration moving(BuildContext context, int ms) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: ms);

/// Comes up from the bottom edge, where it then stays.
class RiseIn extends StatelessWidget {
  const RiseIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0, end: 1),
    duration: moving(context, 240),
    curve: _ease,
    builder: (_, t, child) => ClipRect(
      child: Align(alignment: Alignment.topCenter, heightFactor: t, child: child),
    ),
    child: child,
  );
}

/// Takes the height of what is in it, and gets there smoothly when that changes.
class Grow extends StatelessWidget {
  const Grow({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(duration: const Duration(milliseconds: 240), curve: _ease, alignment: Alignment.topCenter, child: child);
}

/// The picture of an empty list: a conversation, in the two colours of the app. One side says
/// something, then the other answers. It happens once and stays as a still picture.
class TwoVoices extends StatefulWidget {
  const TwoVoices({super.key, required this.first, required this.second});
  final Color first, second;

  @override
  State<TwoVoices> createState() => _TwoVoicesState();
}

class _TwoVoicesState extends State<TwoVoices> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      c.value = 1;
    } else if (c.isDismissed) {
      c.forward();
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size(116, 56), painter: _Voices(c, widget.first, widget.second)),
  );
}

class _Voices extends CustomPainter {
  _Voices(this.t, this.first, this.second) : super(repaint: t);
  final Animation<double> t;
  final Color first, second;

  static const _heights = [0.35, 0.7, 1.0, 0.55, 0.3, 0.45, 0.85, 0.6, 0.95, 0.4];

  @override
  void paint(Canvas canvas, Size size) {
    const width = 6.0;
    final step = (size.width - width) / (_heights.length - 1);
    for (final (i, h) in _heights.indexed) {
      // Each bar starts a little after the one before it, from a dot to its height.
      final own = _ease.transform(((t.value - i * 0.06) / 0.4).clamp(0.0, 1.0));
      final tall = width + (size.height * h - width) * own;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i * step, (size.height - tall) / 2, width, tall), const Radius.circular(width / 2)),
        Paint()..color = i < 5 ? first : second,
      );
    }
  }

  @override
  bool shouldRepaint(_Voices old) => old.first != first || old.second != second;
}

/// The star of a recording. It pops when it is given, not when the row merely scrolls in.
class StarMark extends StatefulWidget {
  const StarMark({super.key, required this.on, required this.color, required this.label});
  final bool on;
  final Color color;
  final String label;

  @override
  State<StarMark> createState() => _StarMarkState();
}

class _StarMarkState extends State<StarMark> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  @override
  void didUpdateWidget(StarMark old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && !MediaQuery.disableAnimationsOf(context)) c.forward(from: 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.on
      ? Padding(
          padding: const EdgeInsets.only(left: 5),
          child: ScaleTransition(
            scale: c.drive(Tween(begin: 0.4, end: 1.0).chain(CurveTween(curve: _ease))),
            child: Icon(Icons.star_rounded, size: 20, color: widget.color, semanticLabel: widget.label),
          ),
        )
      : const SizedBox.shrink();
}
