import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> arb(String lang) => jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> keys(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@')).toSet();

/// The names in braces, without the plural and select machinery around them.
Set<String> placeholders(String text) => RegExp(r'\{(\w+)[,}]').allMatches(text).map((m) => m.group(1)!).toSet();

void main() {
  final en = arb('en');
  for (final lang in ['ru', 'sr']) {
    final other = arb(lang);

    test('$lang has every text that English has, and no extra ones', () {
      expect(keys(other).difference(keys(en)), isEmpty, reason: 'only in $lang');
      expect(keys(en).difference(keys(other)), isEmpty, reason: 'missing in $lang');
    });

    test('$lang has no empty text', () {
      expect(keys(other).where((k) => (other[k] as String).trim().isEmpty), isEmpty);
    });

    test('$lang uses the same placeholders as English', () {
      for (final k in keys(en)) {
        if (!other.containsKey(k)) continue;
        expect(placeholders(other[k] as String), placeholders(en[k] as String), reason: k);
      }
    });
  }

  test('Serbian is written in Latin script', () {
    final sr = arb('sr');
    final cyrillic = RegExp(r'[\u0400-\u04FF]');
    expect(keys(sr).where((k) => cyrillic.hasMatch(sr[k] as String)), isEmpty);
  });
}
