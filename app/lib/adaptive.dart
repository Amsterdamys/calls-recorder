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
