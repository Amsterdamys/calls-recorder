import 'package:callrec/lang.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('with no choice made, a Russian phone gets Russian', () => expect(langFor('', ['ru']), 'ru'));
  test('with no choice made, a Serbian phone gets Serbian', () => expect(langFor('', ['sr']), 'sr'));
  test('with no choice made, an English phone gets English', () => expect(langFor('', ['en']), 'en'));
  test('a phone in any other language gets English', () => expect(langFor('', ['de']), 'en'));
  test('a phone with no language reported gets English', () => expect(langFor('', []), 'en'));
  // The Honor this was found on: English (Serbia) first, Russian second.
  test('English first and Russian second gives English', () => expect(langFor('', ['en', 'ru']), 'en'));
  test('a first language the app does not have is skipped for the second one', () => expect(langFor('', ['de', 'ru']), 'ru'));
  test('a language chosen in the app wins over the phone', () => expect(langFor('ru', ['sr']), 'ru'));
  test('English chosen in the app wins over a Russian phone', () => expect(langFor('en', ['ru']), 'en'));
  test('a choice the app does not know falls back to the phone', () => expect(langFor('xx', ['sr']), 'sr'));

  test('Serbian is shown in Latin script', () {
    expect(localeFor('sr').languageCode, 'sr');
    expect(localeFor('sr').scriptCode, 'Latn');
  });
  test('Russian and English map to their own locales', () {
    expect(localeFor('ru'), const Locale('ru'));
    expect(localeFor('en'), const Locale('en'));
  });
}
