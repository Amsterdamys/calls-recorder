import 'dart:convert';

import 'package:callrec/api.dart';
import 'package:callrec/home.dart';
import 'package:callrec/l10n/l.dart';
import 'package:callrec/lang.dart';
import 'package:callrec/main.dart';
import 'package:callrec/settings.dart';
import 'package:callrec/setup.dart';
import 'package:callrec/status_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// What the Android side reports, for one moment of the setup.
Map<String, dynamic> state({
  bool dev = true,
  bool wifi = true,
  Object? debugging = true,
  bool canToggle = false,
  bool paired = false,
  bool up = false,
  bool pairingActive = false,
  int pairPort = -1,
  String pairError = '',
  String startError = '',
  bool perms = true,
  String maker = 'google',
  String lang = '',
  String kind = '',
  bool everPaired = false,
  bool callOk = false,
  bool keepDone = false,
}) =>
    {
      'armed': up,
      'code': up ? 'armed' : (paired ? 'helper_down' : 'not_paired'),
      'kind': kind,
      'sdk': 35,
      'title': 'Setup is not finished',
      'detail': 'Calls are not recorded yet. The setup is done once and takes about five minutes.',
      'helper': up ? {'build': 1, 'checkOk': true} : null,
      'inCall': false,
      'link': {
        'devOptions': dev,
        'wifi': wifi,
        'wirelessDebugging': debugging,
        'canToggle': canToggle,
        'paired': paired,
        'everPaired': everPaired || paired,
        'callOk': callOk,
        'pairing': {'active': pairingActive, 'port': pairPort, 'busy': false, 'error': pairError},
        'starting': false,
        'startError': startError,
      },
      'perms': {'notifications': perms, 'callLog': perms, 'overlay': perms, 'allFiles': perms, 'battery': perms},
      'prefs': {'enabled': true, 'quality': 64, 'autoDeleteDays': 30, 'keepDone': keepDone},
      'dir': '/storage/emulated/0/Recordings/CallRecorder',
      'lang': lang,
      // What the Android side resolved: the choice, or else the phone's language.
      'langNow': lang.isEmpty ? 'en' : lang,
      'maker': maker,
      'version': '1.2.1 (7)',
    };

const longError = 'Could not connect to Wireless debugging: failed to connect to /127.0.0.1 (port 38567) from /127.0.0.1 (port 51234) after 3000ms';

final recordings = [
  {'key': 'a', 'path': '/x/a.m4a', 'file': 'a.m4a', 'startMs': DateTime.now().millisecondsSinceEpoch - 3600000, 'durMs': 222000, 'name': 'Aleksandar Jovanović Petrović (posao)', 'number': '+381 60 1234567', 'type': 1, 'star': true},
  {'key': 'b', 'path': '/x/b.m4a', 'file': 'b.m4a', 'startMs': DateTime.now().millisecondsSinceEpoch - 3 * 86400000, 'durMs': 5000, 'name': '', 'number': '', 'type': 0},
  {'key': 'c', 'path': '/x/c.m4a', 'file': 'c.m4a', 'startMs': DateTime(2025, 3, 9, 8, 5).millisecondsSinceEpoch, 'durMs': 7200000, 'name': '', 'number': '+7 912 345-67-89', 'type': 2},
];

/// Shows [page] on a narrow phone in [lang], tall enough that the whole page is laid out,
/// and fails when anything does not fit.
Future<AppModel> show(WidgetTester t, String lang, Map<String, dynamic> raw, Widget Function(AppModel) page,
    {double scale = 1, double width = 360, List<Map<String, dynamic>>? recs}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 5000);
  addTearDown(t.view.reset);
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
    return switch (call.method) { 'state' => jsonEncode(raw), 'recordings' => jsonEncode(recs ?? recordings), 'lang' => lang, _ => null };
  });
  final model = AppModel();
  await t.pumpWidget(MaterialApp(
    // The app's own theme: the pages take their text sizes from it.
    theme: appTheme(Brightness.light),
    locale: localeFor(lang),
    supportedLocales: [for (final c in languages.keys) localeFor(c)],
    localizationsDelegates: L.localizationsDelegates,
    builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    home: page(model),
  ));
  await t.pump(const Duration(milliseconds: 50));
  await t.pump(const Duration(milliseconds: 50));
  return model;
}

Future<void> close(WidgetTester t, AppModel model) async {
  await t.pumpWidget(const SizedBox());
  model.dispose();
}

void main() {
  setUpAll(() => initializeDateFormatting());

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    final moments = <String, (Map<String, dynamic>, String)>{
      'step 1': (state(dev: false, wifi: false, debugging: false), l.s1Button),
      'step 1, notifications not allowed yet': (state(dev: false, wifi: false, debugging: false, perms: false), l.notifTitle),
      'step 2': (state(wifi: false, debugging: false), l.s2Button),
      'step 3': (state(debugging: false), l.s3Button),
      'step 3, the phone hides the switch': (state(debugging: null), l.s3Confirm),
      'step 3, the app may flip the switch': (state(debugging: false, canToggle: true), l.s3CanToggle),
      'step 4, before pairing': (state(), l.s4Button),
      'step 4, waiting for the code, notifications off': (state(pairingActive: true, perms: false, pairError: longError), l.pairWaiting),
      'step 4, code screen found': (state(pairingActive: true, pairPort: 40111), l.pairFound),
      'step 5, with an error': (state(paired: true, startError: longError), l.s5Button),
      'step 5, no Wi-Fi': (state(paired: true, startError: longError, kind: 'wifi'), l.s2Button),
      'step 5, Wireless debugging off': (state(paired: true, startError: longError, kind: 'debugging'), l.actionDebugging),
      'done, the phone was told to keep the app': (state(paired: true, up: true, keepDone: true), l.doneTitle),
      'done, on a Honor': (state(paired: true, up: true, maker: 'honor'), l.keepHonor),
      'done, on a Xiaomi': (state(paired: true, up: true, maker: 'xiaomi'), l.keepXiaomi),
      'done, on a Samsung': (state(paired: true, up: true, maker: 'samsung'), l.keepSamsung),
      'done, on another phone': (state(paired: true, up: true), l.keepOther),
    };

    for (final e in moments.entries) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('$lang, setup, ${e.key}, text size $scale: everything fits and the right text is shown', (t) async {
          final model = await show(t, lang, e.value.$1, (m) => SetupPage(model: m), scale: scale);
          expect(find.text(e.value.$2), findsWidgets);
          expect(find.text(l.setupTitle), findsOneWidget);
          await close(t, model);
        });
      }
    }

    for (final scale in [1.0, 1.3]) {
      testWidgets('$lang, setup, step 6, text size $scale: the test call is asked for until a call is recorded', (t) async {
        final model = await show(t, lang, state(paired: true, up: true), (m) => SetupPage(model: m), scale: scale, recs: []);
        expect(find.text(l.s6Waiting), findsOneWidget);
        expect(find.text(l.stepOf(6)), findsOneWidget);
        expect(find.text(l.doneTitle), findsNothing);
        await close(t, model);
      });
    }

    testWidgets('$lang, setup: a recorded call ends the setup', (t) async {
      final model = await show(t, lang, state(paired: true, up: true, callOk: true), (m) => SetupPage(model: m), recs: []);
      expect(find.text(l.doneTitle), findsOneWidget);
      expect(find.text(l.s6Done), findsOneWidget);
      await close(t, model);
    });

    testWidgets('$lang, setup: what the setup changes is told when asked', (t) async {
      final model = await show(t, lang, state(dev: false, wifi: false, debugging: false), (m) => SetupPage(model: m));
      expect(find.text(l.whatChangesText), findsNothing);
      await t.tap(find.text(l.whatChanges));
      await t.pump();
      expect(find.text(l.whatChangesText), findsOneWidget);
      await close(t, model);
    });

    for (final scale in [1.0, 1.3]) {
      testWidgets('$lang, main screen with no Wi-Fi, text size $scale: the button opens the Wi-Fi settings', (t) async {
        final sent = <MethodCall>[];
        final raw = state(paired: true, startError: longError, kind: 'wifi');
        final model = await show(t, lang, raw, (m) => HomePage(model: m), scale: scale);
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
          sent.add(call);
          return switch (call.method) { 'state' => jsonEncode(raw), 'recordings' => jsonEncode(recordings), _ => null };
        });
        await t.tap(find.text(l.s2Button));
        await t.pump();
        expect(sent.where((c) => c.method == 'fix').map((c) => c.arguments), [
          {'what': 'wifi'}
        ]);
        await close(t, model);
      });

      testWidgets('$lang, several recordings ticked, text size $scale: the bar offers star, share and delete', (t) async {
        final model = await show(t, lang, state(paired: true, up: true), (m) => HomePage(model: m), scale: scale);
        await t.longPress(find.text(l.unknownNumber));
        await t.pump();
        expect(find.text(l.selectedCount(1)), findsOneWidget);
        await t.tap(find.text('+7 912 345-67-89'));
        await t.pump();
        expect(find.text(l.selectedCount(2)), findsOneWidget);
        await t.tap(find.byTooltip(l.delete));
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text(l.deleteManyTitle(2)), findsOneWidget);
        await close(t, model);
      });

      testWidgets('$lang, status page with all permissions, text size $scale: they are one line until asked for', (t) async {
        final model = await show(t, lang, state(paired: true, up: true), (m) => StatusPage(model: m), scale: scale);
        expect(find.text(l.permsAllOk), findsOneWidget);
        expect(find.text(l.permBattery), findsNothing);
        await t.tap(find.text(l.permsShow));
        await t.pump();
        expect(find.text(l.permBattery), findsOneWidget);
        await close(t, model);
      });
    }

    testWidgets('$lang, settings: undoing the setup is explained', (t) async {
      final model = await show(t, lang, state(paired: true, up: true), (m) => SettingsPage(model: m));
      await t.tap(find.text(l.undoSetup));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(l.undoText), findsOneWidget);
      await close(t, model);
    });

    testWidgets('$lang, setup: typing the code in the app fits too', (t) async {
      final model = await show(t, lang, state(pairingActive: true), (m) => SetupPage(model: m));
      await t.tap(find.text(l.typeHere));
      await t.pump();
      expect(find.text(l.pairingCode), findsOneWidget);
      expect(find.text(l.port), findsOneWidget);
      await close(t, model);
    });

    for (final scale in [1.0, 1.3]) {
      testWidgets('$lang, status page with permissions missing, text size $scale: everything fits', (t) async {
        final model = await show(t, lang, state(paired: true, up: true, perms: false), (m) => StatusPage(model: m), scale: scale);
        expect(find.text(l.permBattery), findsOneWidget);
        expect(find.text(l.restrictedHint), findsOneWidget);
        await close(t, model);
      });

      testWidgets('$lang, settings, text size $scale: everything fits', (t) async {
        final model = await show(t, lang, state(paired: true, up: true, lang: lang), (m) => SettingsPage(model: m), scale: scale);
        expect(find.text(l.deleteOld), findsOneWidget);
        expect(find.text(languages[lang]!), findsOneWidget);
        await close(t, model);
      });

      testWidgets('$lang, main screen before the setup, text size $scale: everything fits', (t) async {
        final model = await show(t, lang, state(dev: false, wifi: false, debugging: false), (m) => HomePage(model: m, openSetupFirst: false), scale: scale);
        expect(find.text(l.cardSetupTitle), findsOneWidget);
        expect(find.text(l.actionSetUp), findsOneWidget);
        expect(find.text(l.filterIncoming), findsOneWidget);
        expect(find.text(l.unknownNumber), findsOneWidget);
        await close(t, model);
      });
    }

    // Found on a Honor 359 wide: "Входящие" and "Исходящие" were broken over two lines.
    for (final width in [320.0, 360.0, 412.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('$lang, $width wide, text size $scale: the labels of the row buttons stay on one line', (t) async {
          var model = await show(t, lang, state(paired: true, up: true), (m) => HomePage(model: m), scale: scale, width: width);
          for (final label in [l.filterAll, l.filterIncoming, l.filterOutgoing]) {
            expect(t.renderObject<RenderBox>(find.text(label)).size.height, lessThan(30 * scale), reason: label);
          }
          await close(t, model);
          model = await show(t, lang, state(paired: true, up: true), (m) => SettingsPage(model: m), scale: scale, width: width);
          for (final label in [l.qSmall, l.qStandard, l.qHigh]) {
            expect(t.renderObject<RenderBox>(find.text(label)).size.height, lessThan(30 * scale), reason: label);
          }
          await close(t, model);
        });
      }
    }

    testWidgets('$lang: the language list offers the phone, English, Serbian and Russian', (t) async {
      final model = await show(t, lang, state(paired: true, up: true), (m) => SettingsPage(model: m));
      await t.tap(find.text(l.language));
      await t.pump(const Duration(milliseconds: 300));
      for (final name in [l.languageSystem, 'English', 'Srpski', 'Русский']) {
        expect(find.descendant(of: find.byType(SimpleDialog), matching: find.text(name)), findsOneWidget);
      }
      await close(t, model);
    });
  }

  testWidgets('on a phone that was never set up, the Setup page opens by itself', (t) async {
    final model = await show(t, 'en', state(dev: false, wifi: false, debugging: false), (m) => HomePage(model: m));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Step 1 of 6'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('after the pairing was lost, the main screen stays and offers to pair again', (t) async {
    final model = await show(t, 'en', state(everPaired: true, kind: 'trust'), (m) => HomePage(model: m));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Pair again'), findsOneWidget);
    expect(find.text('Step 4 of 6'), findsNothing);
    await close(t, model);
  });

  testWidgets('the player controls have names for a screen reader and are large enough to hit', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.tap(find.text('Unknown number'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(find.byTooltip('Playback speed'), findsOneWidget);
    expect(t.getSize(find.byType(Slider)).height, greaterThanOrEqualTo(48));
    expect(t.getSize(find.byWidgetPredicate((w) => w is SegmentedButton)).height, greaterThanOrEqualTo(48));
    await close(t, model);
  });

  testWidgets('a recording row tells a screen reader the direction of the call and its star', (t) async {
    final handle = t.ensureSemantics();
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    expect(find.bySemanticsLabel(RegExp('Incoming call')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Outgoing call')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Starred')), findsOneWidget);
    await close(t, model);
    handle.dispose();
  });

  testWidgets('a finished setup step and a failed check are said in words, not only drawn', (t) async {
    final handle = t.ensureSemantics();
    var model = await show(t, 'en', state(debugging: false), (m) => SetupPage(model: m));
    // The words come right before the name of the step they belong to.
    expect(find.bySemanticsLabel(RegExp(r'Done\s+Turn on Developer options')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp(r'Done\s+Connect to Wi-Fi')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp(r'Done\s+Turn on Wireless debugging')), findsNothing);
    await close(t, model);
    model = await show(t, 'en', state(paired: true, startError: longError), (m) => StatusPage(model: m));
    expect(find.bySemanticsLabel(RegExp(r'Problem\s+Recorder running')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp(r'In order\s+One-time setup')), findsWidgets);
    await close(t, model);
    handle.dispose();
  });

  testWidgets('the screens are redrawn only when something has changed', (t) async {
    var clock = 0;
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
      // The helper's clock is different in every answer; nothing else is.
      final raw = state(paired: true, up: true);
      (raw['helper'] as Map)['now'] = clock++;
      return switch (call.method) { 'state' => jsonEncode(raw), 'recordings' => jsonEncode(recordings), _ => null };
    });
    await t.pump(const Duration(seconds: 2));
    var redraws = 0;
    model.addListener(() => redraws++);
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(clock, greaterThan(20));
    expect(redraws, 0);
    await close(t, model);
  });

  testWidgets('page titles and panel headlines are the large title of the type scale', (t) async {
    // Found on the emulator: a style built from the theme before Flutter fills in its sizes
    // has no size, and the title in the top bar came out at 14.
    final model = await show(t, 'en', state(paired: true, startError: longError, kind: 'wifi'), (m) => HomePage(model: m));
    for (final title in ['Call Recorder', 'Not recording']) {
      final style = t.renderObject<RenderParagraph>(find.text(title)).text.style!;
      expect(style.fontSize, 22, reason: title);
      expect(style.fontWeight, FontWeight.w600, reason: title);
    }
    await close(t, model);
  });

  testWidgets('on a tablet the content keeps a readable width', (t) async {
    var model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m), width: 1280);
    expect(t.getSize(find.byType(ListTile).first).width, lessThanOrEqualTo(640));
    await close(t, model);
    final l = lookupL(localeFor('en'));
    model = await show(t, 'en', state(dev: false, wifi: false, debugging: false), (m) => SetupPage(model: m), width: 1280);
    expect(t.getSize(find.text(l.setupIntro)).width, lessThanOrEqualTo(640));
    await close(t, model);
  });

  testWidgets('with the phone on its side the player is one row and leaves the list its place', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    t.view.physicalSize = const Size(800, 360);
    await t.pump();
    await t.tap(find.byType(ListTile).first);
    await t.pump(const Duration(milliseconds: 400));
    expect(t.getSize(find.byType(PlayerBar)).height, lessThan(100));
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('choosing a language saves it and switches the app at once', (t) async {
    final sent = <MethodCall>[];
    final model = await show(t, 'en', state(paired: true, up: true), (m) => SettingsPage(model: m));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
      sent.add(call);
      return call.method == 'state' ? jsonEncode(state(paired: true, up: true, lang: 'sr')) : (call.method == 'recordings' ? '[]' : null);
    });
    await t.tap(find.text('Language'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Srpski'));
    await t.pump(const Duration(milliseconds: 300));
    final saved = sent.where((c) => c.method == 'setPref').toList();
    expect(saved.length, 1);
    expect(saved.first.arguments, {'key': 'lang', 'value': 'sr'});
    expect(model.lang.value, 'sr');
    await close(t, model);
  });
}
