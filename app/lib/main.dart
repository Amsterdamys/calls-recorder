import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'api.dart';
import 'home.dart';
import 'l10n/l.dart';
import 'lang.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge to edge: without this the phone's bars are black bands with unreadable icons.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await initializeDateFormatting();
  // Known before the first frame, so the app does not start in one language and switch to another.
  // The Android side answers with the language to show: the choice made in Settings, or the phone's.
  var lang = '';
  try {
    lang = await Api.lang();
  } catch (_) {}
  runApp(CallRecApp(lang: lang));
}

/// The look of the app in one of its two themes: colours from one seed, and the type scale.
ThemeData appTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF2F7D6D), brightness: b);
  // The Material type scale with two roles tuned for this app. The screens take every text
  // style from here and set no font sizes of their own.
  // Only what differs from Material is set here: the sizes of the other roles are filled in
  // by Flutter when the theme is used, so they cannot be read from this object.
  final base = ThemeData(useMaterial3: true, colorScheme: scheme).textTheme;
  final textTheme = base.copyWith(
    // Page titles in the top bar and the headline of a status panel.
    titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w600),
    // Notes, details and footers: one step up from Material's 12, they carry instructions.
    bodySmall: base.bodySmall?.copyWith(fontSize: 13, height: 1.4, letterSpacing: 0.2),
    bodyMedium: base.bodyMedium?.copyWith(height: 1.4),
    // Section headings.
    titleSmall: base.titleSmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      // The app draws behind the phone's status bar, so the clock and the battery need the
      // colour that shows on the app's own surface.
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: b == Brightness.dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: b,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: b == Brightness.dark ? Brightness.light : Brightness.dark,
      ),
      surfaceTintColor: Colors.transparent,
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 20)),
    splashFactory: InkSparkle.splashFactory,
  );
}

class CallRecApp extends StatefulWidget {
  const CallRecApp({super.key, this.lang = ''});

  /// The language to show, empty when the Android side could not be asked.
  final String lang;

  @override
  State<CallRecApp> createState() => _CallRecAppState();
}

class _CallRecAppState extends State<CallRecApp> {
  late final model = AppModel()..lang.value = widget.lang;

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: model.lang,
      builder: (context, lang, _) => MaterialApp(
        title: 'Call Recorder',
        debugShowCheckedModeBanner: false,
        locale: lang.isEmpty ? null : localeFor(lang),
        supportedLocales: [for (final code in languages.keys) localeFor(code)],
        localizationsDelegates: L.localizationsDelegates,
        localeListResolutionCallback: (device, _) => localeFor(langFor('', [for (final d in device ?? const <Locale>[]) d.languageCode])),
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        home: HomePage(model: model),
      ),
    );
  }
}
