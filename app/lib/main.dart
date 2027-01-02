import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'api.dart';
import 'home.dart';
import 'l10n/l.dart';
import 'lang.dart';
import 'look.dart';
import 'update.dart';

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

class CallRecApp extends StatefulWidget {
  const CallRecApp({super.key, this.lang = ''});

  /// The language to show, empty when the Android side could not be asked.
  final String lang;

  @override
  State<CallRecApp> createState() => _CallRecAppState();
}

class _CallRecAppState extends State<CallRecApp> {
  late final model = AppModel()..lang.value = widget.lang;
  late final sources = makeSources(model);
  late final codes = UpdateCodes(model, sources);
  late final updater = makeUpdater(model, sources: sources);

  @override
  void dispose() {
    updater.dispose();
    codes.dispose();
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
        // Around every page, so that Settings finds the updater too.
        builder: (_, child) => UpdateScope(updater: updater, codes: codes, child: child!),
        home: UpdateHost(
          model: model,
          updater: updater,
          child: HomePage(model: model),
        ),
      ),
    );
  }
}
