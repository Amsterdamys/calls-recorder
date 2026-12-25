import 'package:flutter/material.dart';

/// The widest a column of content gets. On a tablet a full-width line of text runs to almost
/// two hundred characters, which nobody can read; past this width the content is centred.
const contentWidth = 640.0;

/// The body of a page: kept clear of the camera cutout and of a navigation bar at the side
/// when the phone is turned, and held to [contentWidth] on a wide screen. Top and bottom are
/// left to the page, which scrolls under the phone's bars.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: contentWidth),
        child: child,
      ),
    ),
  );
}

/// The bar at the top, in line with the column of [PageBody] on a wide screen. Its colour
/// still runs from edge to edge.
class PageBar extends StatelessWidget implements PreferredSizeWidget {
  const PageBar({super.key, this.leading, this.title, this.actions, this.color});
  final Widget? leading, title;
  final List<Widget>? actions;
  final Color? color;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final fill = color ?? Theme.of(context).colorScheme.surface;
    return ColoredBox(
      color: fill,
      child: PageBody(
        child: AppBar(backgroundColor: fill, leading: leading, title: title, actions: actions),
      ),
    );
  }
}
