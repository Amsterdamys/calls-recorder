import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';

/// The colours of one direction of a call: a pale [tint] for the row, a [strong] colour for
/// the round mark, the star, the outline of the row being played and the player itself.
class Tone {
  const Tone(this.tint, this.strong);
  final Color tint, strong;
}

/// What the app adds to the Material scheme. Colour has two jobs here and no others:
/// it says which way a call went, and whether calls are being recorded.
class Look extends ThemeExtension<Look> {
  const Look({required this.incoming, required this.outgoing, required this.unknown, required this.ok, required this.on});

  /// Cool for a call that came in, warm for a call that was made, grey when it is not known.
  final Tone incoming, outgoing, unknown;

  /// "Recording works": the status panel, the ticks of the checklists, a switch that is on.
  final Color ok;

  /// What is drawn on [ok], on the scheme's red and on the strong colour of a tone.
  final Color on;

  static Look of(BuildContext context) => Theme.of(context).extension<Look>()!;

  Tone tone(Recording r) => r.incoming ? incoming : (r.outgoing ? outgoing : unknown);

  @override
  Look copyWith() => this;

  @override
  Look lerp(Look? other, double t) => t < 0.5 || other == null ? this : other;
}

const _lightLook = Look(
  incoming: Tone(Color(0xFFE1EAF7), Color(0xFF2456A6)),
  outgoing: Tone(Color(0xFFF8E8D7), Color(0xFFA3541A)),
  unknown: Tone(Color(0xFFECECEA), Color(0xFF5B5C60)),
  ok: Color(0xFF0B7A4B),
  on: Color(0xFFFFFFFF),
);

const _darkLook = Look(
  incoming: Tone(Color(0xFF16263B), Color(0xFF8FB6F5)),
  outgoing: Tone(Color(0xFF3A2816), Color(0xFFF2B47C)),
  unknown: Tone(Color(0xFF1D1E21), Color(0xFFA9AAAE)),
  ok: Color(0xFF3DD68C),
  on: Color(0xFF0E0F11),
);

// Everything that is not a tone or a state is neutral: an ink and a ground, and greys between.
const _light = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF17181B),
  onPrimary: Color(0xFFFAFAF9),
  primaryContainer: Color(0xFFECECEA),
  onPrimaryContainer: Color(0xFF17181B),
  secondary: Color(0xFF56575A),
  onSecondary: Color(0xFFFAFAF9),
  secondaryContainer: Color(0xFFE6E6E3),
  onSecondaryContainer: Color(0xFF17181B),
  tertiary: Color(0xFFA3541A),
  onTertiary: Color(0xFFFAFAF9),
  tertiaryContainer: Color(0xFFF8E8D7),
  onTertiaryContainer: Color(0xFF17181B),
  // Red is one solid colour with white on it, for the panel and for a mark alike.
  error: Color(0xFFC2182B),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFC2182B),
  onErrorContainer: Color(0xFFFFFFFF),
  surface: Color(0xFFFAFAF9),
  onSurface: Color(0xFF17181B),
  onSurfaceVariant: Color(0xFF56575A),
  outline: Color(0xFF8A8B8D),
  outlineVariant: Color(0xFFDEDEDC),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFFFFFF),
  surfaceContainer: Color(0xFFF1F1EF),
  surfaceContainerHigh: Color(0xFFECECEA),
  surfaceContainerHighest: Color(0xFFE4E4E1),
  inverseSurface: Color(0xFF17181B),
  onInverseSurface: Color(0xFFFAFAF9),
  inversePrimary: Color(0xFFEDEEF0),
  surfaceTint: Colors.transparent,
);

const _dark = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFEDEEF0),
  onPrimary: Color(0xFF0E0F11),
  primaryContainer: Color(0xFF232427),
  onPrimaryContainer: Color(0xFFEDEEF0),
  secondary: Color(0xFFAFB0B3),
  onSecondary: Color(0xFF0E0F11),
  secondaryContainer: Color(0xFF2B2C30),
  onSecondaryContainer: Color(0xFFEDEEF0),
  tertiary: Color(0xFFF2B47C),
  onTertiary: Color(0xFF0E0F11),
  tertiaryContainer: Color(0xFF3A2816),
  onTertiaryContainer: Color(0xFFEDEEF0),
  error: Color(0xFFFF6B7A),
  onError: Color(0xFF0E0F11),
  errorContainer: Color(0xFFFF6B7A),
  onErrorContainer: Color(0xFF0E0F11),
  surface: Color(0xFF0E0F11),
  onSurface: Color(0xFFEDEEF0),
  onSurfaceVariant: Color(0xFFAFB0B3),
  outline: Color(0xFF77787B),
  outlineVariant: Color(0xFF2E2F33),
  surfaceContainerLowest: Color(0xFF0A0B0C),
  surfaceContainerLow: Color(0xFF1A1B1E),
  surfaceContainer: Color(0xFF1D1E21),
  surfaceContainerHigh: Color(0xFF232427),
  surfaceContainerHighest: Color(0xFF2B2C30),
  inverseSurface: Color(0xFFEDEEF0),
  onInverseSurface: Color(0xFF0E0F11),
  inversePrimary: Color(0xFF17181B),
  surfaceTint: Colors.transparent,
);

/// The corners of the app: rows and buttons, cards, and the panels that lead a page.
const rowRadius = 16.0, cardRadius = 18.0, panelRadius = 22.0;

const _family = 'Onest';

/// The look of the app in one of its two themes. The screens take every colour and every
/// text style from here and set no font sizes of their own.
ThemeData appTheme(Brightness b) {
  final scheme = b == Brightness.dark ? _dark : _light;
  final look = b == Brightness.dark ? _darkLook : _lightLook;
  // The sizes are written out: a text theme read back from ThemeData has none until Flutter
  // localizes it, so a style copied from there would come without a size.
  TextStyle style(double size, FontWeight weight, {double? height, double spacing = 0, Color? color}) =>
      TextStyle(fontFamily: _family, fontSize: size, fontWeight: weight, height: height, letterSpacing: spacing, color: color ?? scheme.onSurface);
  final textTheme = TextTheme(
    // The headline of the panel that leads a page: "Ready to record", "Not recording".
    headlineSmall: style(26, FontWeight.w700, height: 1.12, spacing: -0.3),
    // Page titles in the top bar.
    titleLarge: style(22, FontWeight.w700, spacing: -0.2),
    // Names in the list, titles of the checks and of the setup steps.
    titleMedium: style(16.5, FontWeight.w600, height: 1.25),
    // Section and day headings.
    titleSmall: style(13, FontWeight.w700, height: 1.3),
    bodyLarge: style(16, FontWeight.w400, height: 1.4),
    bodyMedium: style(14.5, FontWeight.w400, height: 1.4),
    // Notes, details and footers: they carry instructions, so they are not smaller than this.
    bodySmall: style(13.5, FontWeight.w400, height: 1.4),
    labelLarge: style(14.5, FontWeight.w600),
    labelMedium: style(13, FontWeight.w500),
    labelSmall: style(12, FontWeight.w500),
  );
  final button = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: _family,
    colorScheme: scheme,
    textTheme: textTheme,
    extensions: [look],
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      titleTextStyle: textTheme.titleLarge,
      // The app draws behind the phone's status bar, so the clock and the battery need the
      // colour that shows on the app's own surface.
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: b == Brightness.dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: b,
        systemNavigationBarColor: Colors.transparent,
        // Three buttons at the bottom get a veil of the phone's own, so that they and the text
        // under them stay apart. With gestures there is only the thin line, and no veil.
        systemNavigationBarContrastEnforced: true,
        systemNavigationBarIconBrightness: b == Brightness.dark ? Brightness.light : Brightness.dark,
      ),
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(side: WidgetStatePropertyAll(BorderSide(color: scheme.outline, width: 1.5))),
    ),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(textStyle: WidgetStatePropertyAll(textTheme.labelLarge))),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurfaceVariant,
        selectedBackgroundColor: scheme.primary,
        selectedForegroundColor: scheme.onPrimary,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge,
      ),
    ),
    // A switch that is on is green: it is the same statement as "recording works".
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? look.ok : scheme.surfaceContainerHighest),
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? look.on : scheme.outline),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.transparent : scheme.outline),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      titleTextStyle: style(16, FontWeight.w600, height: 1.3),
      subtitleTextStyle: style(13.5, FontWeight.w400, height: 1.4, color: scheme.onSurfaceVariant),
      iconColor: scheme.onSurfaceVariant,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rowRadius)),
      textStyle: textTheme.bodyLarge,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(panelRadius)),
      titleTextStyle: style(20, FontWeight.w700, height: 1.25),
      contentTextStyle: style(14.5, FontWeight.w400, height: 1.4, color: scheme.onSurfaceVariant),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentTextStyle: style(14.5, FontWeight.w500, height: 1.35, color: scheme.onInverseSurface),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    splashFactory: InkSparkle.splashFactory,
  );
}

/// The round mark that leads a row or a panel: one colour for the disc, one for what is on it.
class Mark extends StatelessWidget {
  const Mark({super.key, required this.color, required this.on, required this.child, this.size = 38});
  final Color color, on;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: IconTheme.merge(
      data: IconThemeData(color: on, size: size * 0.5),
      child: child,
    ),
  );
}

/// The look of the search box: a white pill with an outline, as the filters under it.
InputDecoration searchLook(ColorScheme scheme, TextTheme text) {
  OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(28),
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    filled: true,
    fillColor: scheme.surfaceContainerLow,
    hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
    contentPadding: const EdgeInsets.symmetric(vertical: 16),
    enabledBorder: edge(scheme.outlineVariant, 1),
    focusedBorder: edge(scheme.onSurface, 1.5),
  );
}

/// How far something is: a thin rounded line. Without [value] it only shows that work goes on.
class ThinProgress extends StatelessWidget {
  const ThinProgress({super.key, this.value, this.color, this.height = 4});
  final double? value;

  /// The tone of the call it belongs to; the accent of the app when it belongs to none.
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: LinearProgressIndicator(value: value, minHeight: height, color: color, backgroundColor: color?.withValues(alpha: 0.25)),
  );
}

/// The name of a part of a page, or of a day in the list. A screen reader can jump from one to the next.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(8, 12, 8, 8)});
  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
    ),
  );
}

/// A choice that is not the main one: underlined words, in line with the text over them.
class QuietLink extends StatelessWidget {
  const QuietLink(this.text, {super.key, required this.onPressed});
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size(48, 48),
      alignment: Alignment.centerLeft,
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(decoration: TextDecoration.underline),
    ),
    onPressed: onPressed,
    child: Text(text),
  );
}

/// A group of rows on one card, as on the Status and Settings pages.
class Group extends StatelessWidget {
  const Group({super.key, required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 12)});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(cardRadius),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    ),
  );
}
