import 'package:flutter/widgets.dart';

/// The languages of the app, with their own names for the language list.
const languages = {'en': 'English', 'sr': 'Srpski', 'ru': 'Русский'};

/// The language to show: the one chosen in Settings ([pref], empty for none), otherwise the
/// first of the phone's languages ([system], language codes in the user's order) that the app
/// has, otherwise English.
///
/// The Android side decides by the same rule (Lang.kt) and tells the screens; this copy is only
/// for the moment before it has answered. Android hands an app its language list reordered,
/// with a language the app is translated into moved to the front, so on a phone set to English
/// first and Russian second the list seen here starts with Russian.
String langFor(String pref, List<String> system) {
  if (languages.containsKey(pref)) return pref;
  for (final code in system) {
    if (languages.containsKey(code)) return code;
  }
  return 'en';
}

/// Serbian is shown in Latin script, whichever script the phone itself uses.
Locale localeFor(String lang) => lang == 'sr' ? const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn') : Locale(lang);
