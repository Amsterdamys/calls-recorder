import 'package:flutter/material.dart';

/// A label that always stays on one line: when the space is too narrow it gets smaller,
/// it never wraps. For the labels inside buttons that share a row, which are longer in
/// Russian and Serbian than in English.
class OneLine extends StatelessWidget {
  const OneLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false));
}
