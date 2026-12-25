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
