import 'dart:convert';
import 'dart:math';

import 'package:callrec/api.dart';
import 'package:callrec/call_page.dart';
import 'package:callrec/home.dart';
import 'package:callrec/l10n/l.dart';
import 'package:callrec/lang.dart';
import 'package:callrec/look.dart';
import 'package:callrec/motion.dart';
import 'package:callrec/settings.dart';
import 'package:callrec/setup.dart';
import 'package:callrec/status_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio/just_audio.dart';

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
  bool keepSkipped = false,
  bool textSkipped = false,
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
      'prefs': {'enabled': true, 'quality': 64, 'autoDeleteDays': 30, 'keepDone': keepDone, 'keepSkipped': keepSkipped, 'textSkipped': textSkipped},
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
        expect(find.text(l.stepOf(5, 6)), findsOneWidget);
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
        await t.tap(find.text(l.typeHide));
        await t.pump();
        expect(find.text(l.permBattery), findsNothing);
        await close(t, model);
      });
    }

    testWidgets('$lang, settings: deleting old recordings says what goes before anything goes', (t) async {
      final raw = state(paired: true, up: true);
      (raw['prefs'] as Map)['autoDeleteDays'] = 0;
      final model = await show(t, lang, raw, (m) => SettingsPage(model: m));
      final sent = <MethodCall>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
        sent.add(call);
        return switch (call.method) { 'state' => jsonEncode(raw), 'recordings' => jsonEncode(recordings), _ => null };
      });
      Future<void> choose(String answer) async {
        await t.tap(find.text(l.deleteOld));
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(find.text(l.after30));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        // One of the three is older than 30 days and has no star.
        expect(find.text(l.deleteManyTitle(1)), findsOneWidget);
        await t.tap(find.text(answer));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
      }

      await choose(l.cancel);
      expect(sent.where((c) => c.method == 'setPref'), isEmpty);
      await choose(l.delete);
      expect(sent.where((c) => c.method == 'setPref').single.arguments, {'key': 'autoDeleteDays', 'value': 30});
      await close(t, model);
    });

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
    expect(find.text('Step 4 of 8'), findsNothing);
    await close(t, model);
  });

  testWidgets('the player controls have names for a screen reader and are large enough to hit', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.tap(find.text('Unknown number'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(find.byTooltip('Playback speed'), findsOneWidget);
    expect(t.getSize(find.byType(Slider)).height, greaterThanOrEqualTo(48));
    expect(t.getSize(find.byType(DirectionChips)).height, greaterThanOrEqualTo(48));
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
    expect(find.bySemanticsLabel(RegExp(r'Waiting\s+Call audio available')), findsWidgets);
    await close(t, model);
    handle.dispose();
  });

  testWidgets('a list of choices tells a screen reader which one is chosen', (t) async {
    final handle = t.ensureSemantics();
    final model = await show(t, 'en', state(paired: true, up: true), (m) => SettingsPage(model: m));
    await t.tap(find.text('Language'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    Finder choice(String name) => find.descendant(of: find.byType(SimpleDialog), matching: find.text(name));
    expect(t.getSemantics(choice('Same as the phone')), isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true));
    expect(t.getSemantics(choice('English')), isSemantics(isChecked: false, hasCheckedState: true));
    await close(t, model);
    handle.dispose();
  });

  testWidgets('days and parts of a page are headings to a screen reader', (t) async {
    final handle = t.ensureSemantics();
    var model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    expect(t.getSemantics(find.text('Mar 9, 2025')), isSemantics(isHeader: true));
    await close(t, model);
    model = await show(t, 'en', state(paired: true, up: true), (m) => SettingsPage(model: m));
    expect(t.getSemantics(find.text('Storage')), isSemantics(isHeader: true));
    await close(t, model);
    handle.dispose();
  });

  testWidgets('the time of a call follows the clock of the phone, 12 or 24 hours', (t) async {
    var model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    expect(find.textContaining('8:05 AM'), findsOneWidget);
    await close(t, model);
    t.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    addTearDown(t.platformDispatcher.clearAlwaysUse24HourTestValue);
    model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    expect(find.textContaining('08:05'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('the three filters have labels of one size and stay large enough to hit', (t) async {
    for (final lang in languages.keys) {
      final l = lookupL(localeFor(lang));
      for (final (width, scale) in [(320.0, 1.0), (320.0, 1.3), (360.0, 1.0), (360.0, 1.3), (412.0, 1.0)]) {
        final model = await show(t, lang, state(paired: true, up: true), (m) => HomePage(model: m), scale: scale, width: width);
        double drawn(String label) {
          final box = t.renderObject<RenderBox>(find.text(label));
          return (box.localToGlobal(box.size.bottomLeft(Offset.zero)) - box.localToGlobal(Offset.zero)).dy;
        }

        final sizes = [for (final label in [l.filterAll, l.filterIncoming, l.filterOutgoing]) drawn(label)];
        expect(sizes.reduce(max) - sizes.reduce(min), lessThan(1), reason: '$lang $width $scale $sizes');
        expect(t.takeException(), isNull);
        await close(t, model);
      }
    }
  });

  testWidgets('everything on the main screen is large enough for a finger', (t) async {
    final handle = t.ensureSemantics();
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await close(t, model);
    handle.dispose();
  });

  test('a recording that has ended is not playing any more', () {
    expect(sounding(PlayerState(true, ProcessingState.ready)), isTrue);
    expect(sounding(PlayerState(true, ProcessingState.completed)), isFalse);
    expect(sounding(PlayerState(false, ProcessingState.ready)), isFalse);
    expect(sounding(null), isFalse);
  });

  testWidgets('the speed on the button is the speed of the player, also when the bar is new', (t) async {
    final player = AudioPlayer();
    final rec = Api.parseRecordings(jsonEncode(recordings)).first;
    Widget bar(Key key) => PlayerBar(key: key, player: player, recording: rec, onClose: () {});
    final model = await show(t, 'en', state(paired: true, up: true), (m) => Scaffold(body: bar(const Key('list'))));
    expect(find.text('1×'), findsOneWidget);
    await t.tap(find.byTooltip('Playback speed'));
    await t.pump();
    await t.pump();
    expect(find.text('1.5×'), findsOneWidget);
    await t.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), localizationsDelegates: L.localizationsDelegates, home: Scaffold(body: bar(const Key('page')))));
    await t.pump();
    expect(find.text('1.5×'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('a recording hidden by a filter is not ticked any more', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.longPress(find.text('Unknown number'));
    await t.pump();
    await t.tap(find.text('+7 912 345-67-89'));
    await t.pump();
    expect(find.text('2 selected'), findsOneWidget);
    await t.tap(find.text('Outgoing'));
    await t.pump();
    expect(find.text('1 selected'), findsOneWidget);
    await t.tap(find.text('Incoming'));
    await t.pump();
    expect(find.textContaining('selected'), findsNothing);
    await close(t, model);
  });

  testWidgets('deleting says that it is for good', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.longPress(find.text('Unknown number'));
    await t.pump();
    await t.tap(find.byTooltip('Delete'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('This cannot be undone.'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('a recording that could not be deleted is not passed over in silence', (t) async {
    final raw = state(paired: true, up: true);
    final model = await show(t, 'en', raw, (m) => HomePage(model: m));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
      return switch (call.method) { 'state' => jsonEncode(raw), 'recordings' => jsonEncode(recordings), 'delete' => false, _ => null };
    });
    await t.longPress(find.text('Unknown number'));
    await t.pump();
    await t.tap(find.byTooltip('Delete'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Delete'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Not deleted. The phone did not allow it.'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('an empty list says why and leads back to the whole list', (t) async {
    final one = [recordings[1]];
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m), recs: one);
    await t.tap(find.byTooltip('Show starred only'));
    await t.pump();
    expect(find.text('No starred recordings'), findsOneWidget);
    await t.tap(find.text('Outgoing'));
    await t.pump();
    expect(find.text('Nothing matches'), findsOneWidget);
    await t.tap(find.text('Show all'));
    await t.pump();
    expect(find.text('Unknown number'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('the search box has a name for a screen reader', (t) async {
    final handle = t.ensureSemantics();
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.tap(find.byTooltip('Search'));
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await close(t, model);
    handle.dispose();
  });

  testWidgets('the words of a search can be cleared, and the search closed by its name', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.tap(find.byTooltip('Search'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Clear'), findsNothing);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pump();
    expect(find.text('Unknown number'), findsNothing);
    await t.tap(find.byTooltip('Clear'));
    await t.pump();
    expect(find.text('Unknown number'), findsOneWidget);
    await t.tap(find.byTooltip('Close the search'));
    await t.pump();
    expect(find.byType(TextField), findsNothing);
    await close(t, model);
  });

  testWidgets('the star over ticked recordings says whether it gives or takes', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    await t.longPress(find.text('Aleksandar Jovanović Petrović (posao)'));
    await t.pump();
    expect(find.byTooltip('Remove star'), findsOneWidget);
    await t.tap(find.text('Unknown number'));
    await t.pump();
    expect(find.byTooltip('Star'), findsOneWidget);
    await close(t, model);
  });

  test('a part of the notes that only says "none" is an empty part', () {
    final n = Notes.parse(jsonEncode({
      'topic': 'Card',
      'facts': ['The card is blocked.', 'none.'],
      'todo': ['None'],
      'open': ['Нет', 'Nema', 'None of the cards works?'],
    }))!;
    expect(n.facts, ['The card is blocked.']);
    expect(n.todo, isEmpty);
    expect(n.open, ['None of the cards works?']);
  });

  testWidgets('the repair of a stopped recorder is one button on the Status page', (t) async {
    final model = await show(t, 'en', state(paired: true, startError: longError, kind: 'wifi'), (m) => StatusPage(model: m));
    expect(find.text('Open Wi-Fi settings'), findsOneWidget);
    await close(t, model);
  });

  testWidgets('a test that cannot run says when it can', (t) async {
    var model = await show(t, 'en', state(paired: true, startError: longError, kind: 'wifi'), (m) => StatusPage(model: m));
    expect(find.text('Possible as soon as the recorder is running.'), findsOneWidget);
    await close(t, model);
    model = await show(t, 'en', state(paired: true, up: true), (m) => StatusPage(model: m));
    expect(find.text('Possible as soon as the recorder is running.'), findsNothing);
    await close(t, model);
  });

  testWidgets('with animations removed nothing moves during a recording', (t) async {
    final raw = state(paired: true, up: true)..['inCall'] = true;
    raw['helper'] = <String, dynamic>{'build': 1, 'checkOk': true, 'recording': true, 'session': {'hadAudio': true, 'silentMs': 0, 'recordedMs': 65000, 'bothSides': true}};
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var model = await show(t, 'en', raw, (m) => HomePage(model: m));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('1:05'), findsOneWidget);
    expect(t.hasRunningAnimations, isFalse);
    await close(t, model);
    t.platformDispatcher.clearAccessibilityFeaturesTestValue();
    model = await show(t, 'en', raw, (m) => HomePage(model: m));
    expect(t.hasRunningAnimations, isTrue);
    await close(t, model);
  });

  testWidgets('the first screen of the setup has one main button', (t) async {
    var model = await show(t, 'en', state(dev: false, wifi: false, debugging: false, perms: false), (m) => SetupPage(model: m));
    expect(find.byWidgetPredicate((w) => w is FilledButton), findsOneWidget);
    expect(find.ancestor(of: find.text('Allow'), matching: find.byWidgetPredicate((w) => w is FilledButton)), findsOneWidget);
    await close(t, model);
    model = await show(t, 'en', state(dev: false, wifi: false, debugging: false), (m) => SetupPage(model: m));
    expect(find.ancestor(of: find.text('Open About phone'), matching: find.byWidgetPredicate((w) => w is FilledButton)), findsOneWidget);
    await close(t, model);
  });

  testWidgets('“Pair” waits for the code and the port', (t) async {
    final model = await show(t, 'en', state(pairingActive: true), (m) => SetupPage(model: m));
    await t.tap(find.text('Type the code here instead'));
    await t.pump();
    bool on() => t.widget<FilledButton>(find.ancestor(of: find.text('Pair'), matching: find.byType(FilledButton))).enabled;
    expect(on(), isFalse);
    await t.enterText(find.byType(TextField).first, '123456');
    await t.pump();
    expect(on(), isFalse);
    await t.enterText(find.byType(TextField).last, '40111');
    await t.pump();
    expect(on(), isTrue);
    await close(t, model);
  });

  testWidgets('an error of the setup is read out when it appears', (t) async {
    final handle = t.ensureSemantics();
    for (final raw in [state(pairingActive: true, pairError: 'That code did not match.'), state(paired: true, startError: 'That code did not match.')]) {
      final model = await show(t, 'en', raw, (m) => SetupPage(model: m));
      expect(t.getSemantics(find.text('That code did not match.')), isSemantics(isLiveRegion: true));
      await close(t, model);
    }
    handle.dispose();
  });

  testWidgets('on a tablet the top bar begins and ends with the list under it', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m), width: 1000);
    final row = t.getRect(find.ancestor(of: find.text('Aleksandar Jovanović Petrović (posao)'), matching: find.byType(Material)).first);
    expect(t.getTopLeft(find.text('Call Recorder')).dx, closeTo(row.left, 12));
    expect(t.getRect(find.byTooltip('Settings')).right, closeTo(row.right, 16));
    await close(t, model);
  });

  testWidgets('the filters move only when animations are allowed', (t) async {
    for (final removed in [false, true]) {
      t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: removed);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
      await t.pump(const Duration(seconds: 1));
      Color ink() => DefaultTextStyle.of(t.element(find.text('Outgoing'))).style.color!;
      final before = ink();
      await t.tap(find.text('Outgoing'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 40));
      final soon = ink();
      await t.pump(const Duration(seconds: 1));
      expect(soon == ink(), removed);
      expect(ink(), isNot(before));
      await close(t, model);
    }
  });

  testWidgets('the picture of the empty list moves once, and not at all with animations removed', (t) async {
    for (final removed in [false, true]) {
      t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: removed);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m), recs: const []);
      expect(find.byType(TwoVoices), findsOneWidget);
      expect(t.hasRunningAnimations, !removed);
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      expect(t.hasRunningAnimations, isFalse);
      await close(t, model);
    }
  });

  testWidgets('a star pops when it is given, not when it is only shown', (t) async {
    Widget star(bool on) => MaterialApp(home: StarMark(on: on, color: const Color(0xFF000000), label: 'Starred'));
    await t.pumpWidget(star(true));
    expect(t.hasRunningAnimations, isFalse);
    await t.pumpWidget(star(false));
    await t.pumpWidget(star(true));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('on a tablet the buttons over a call stand in line with its content', (t) async {
    final rec = Api.parseRecordings(jsonEncode(recordings)).first;
    final model = await show(t, 'en', state(paired: true, up: true), (m) => CallPage(model: m, player: AudioPlayer(), onStar: (_) async {}, onDelete: (_) async => false, recording: rec), width: 1000);
    expect(t.getRect(find.byTooltip('Back')).left, closeTo((1000 - 640) / 2, 8));
    expect(t.getRect(find.byTooltip('Delete')).right, closeTo((1000 + 640) / 2, 8));
    await close(t, model);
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

  testWidgets('page titles and panel headlines take their size, weight and typeface from the type scale', (t) async {
    // Found on the emulator: a style built from the theme before Flutter fills in its sizes
    // has no size, and the title in the top bar came out at 14.
    final model = await show(t, 'en', state(paired: true, startError: longError, kind: 'wifi'), (m) => HomePage(model: m));
    for (final (title, size) in [('Call Recorder', 22.0), ('Not recording', 26.0)]) {
      final style = t.renderObject<RenderParagraph>(find.text(title)).text.style!;
      expect(style.fontSize, size, reason: title);
      expect(style.fontWeight, FontWeight.w700, reason: title);
      expect(style.fontFamily, 'Onest', reason: title);
    }
    await close(t, model);
  });

  testWidgets('the colour of a row is the direction of its call, and the player takes it over', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    final look = Look.of(t.element(find.byType(HomePage)));
    Color row(String name) => t.widget<Material>(find.ancestor(of: find.text(name), matching: find.byType(Material)).first).color!;
    expect(row('Aleksandar Jovanović Petrović (posao)'), look.incoming.tint);
    expect(row('+7 912 345-67-89'), look.outgoing.tint);
    expect(row('Unknown number'), look.unknown.tint);
    await t.tap(find.text('+7 912 345-67-89'));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.widget<Material>(find.descendant(of: find.byType(PlayerBar), matching: find.byType(Material)).first).color, look.outgoing.strong);
    await close(t, model);
  });

  test('every text and every mark is readable on its ground in both themes', () {
    // WCAG contrast: 4.5 for text, 3 for marks and large headlines.
    double lum(Color c) {
      double ch(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double contrast(Color a, Color b) {
      final x = lum(a), y = lum(b);
      return (max(x, y) + 0.05) / (min(x, y) + 0.05);
    }

    for (final b in Brightness.values) {
      final theme = appTheme(b);
      final s = theme.colorScheme;
      final look = theme.extension<Look>()!;
      for (final tone in [look.incoming, look.outgoing, look.unknown]) {
        expect(contrast(s.onSurface, tone.tint), greaterThanOrEqualTo(7), reason: '$b name on a row');
        expect(contrast(Color.alphaBlend(s.onSurface.withValues(alpha: 0.74), tone.tint), tone.tint), greaterThanOrEqualTo(4.5), reason: '$b second line of a row');
        expect(contrast(look.on, tone.strong), greaterThanOrEqualTo(4.5), reason: '$b player text');
        expect(contrast(tone.strong, tone.tint), greaterThanOrEqualTo(3), reason: '$b mark on a row');
      }
      expect(contrast(look.on, look.ok), greaterThanOrEqualTo(4.5), reason: '$b ready panel');
      expect(contrast(s.onError, s.error), greaterThanOrEqualTo(4.5), reason: '$b not-recording panel');
      expect(contrast(s.onSurfaceVariant, s.surface), greaterThanOrEqualTo(4.5), reason: '$b notes on the page');
      expect(contrast(s.onSurfaceVariant, s.surfaceContainerLow), greaterThanOrEqualTo(4.5), reason: '$b notes on a card');
      expect(contrast(s.onSurfaceVariant, s.surfaceContainerHigh), greaterThanOrEqualTo(4.5), reason: '$b notes on a neutral panel');
      expect(contrast(s.error, s.surfaceContainerLow), greaterThanOrEqualTo(4.5), reason: '$b error text on a card');
      expect(contrast(look.ok, s.surfaceContainerLow), greaterThanOrEqualTo(3), reason: '$b tick on a card');
      expect(contrast(s.outline, s.surfaceContainerLow), greaterThanOrEqualTo(3), reason: '$b not-checked ring');
    }
  });

  testWidgets('on a tablet the content keeps a readable width', (t) async {
    var model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m), width: 1280);
    expect(t.getSize(find.ancestor(of: find.text('Aleksandar Jovanović Petrović (posao)'), matching: find.byType(Material)).first).width, lessThanOrEqualTo(640));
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
    await t.tap(find.text('Aleksandar Jovanović Petrović (posao)'));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.getSize(find.byType(PlayerBar)).height, lessThan(100));
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    await close(t, model);
  });

  for (final lang in languages.keys) {
    testWidgets('$lang: a backup is started from Settings, shown while it runs, and its end is told once', (t) async {
      final l = lookupL(localeFor(lang));
      final sent = <MethodCall>[];
      Map<String, dynamic> raw = state(paired: true, up: true, lang: lang);
      final model = await show(t, lang, raw, (m) => SettingsPage(model: m), scale: 1.3, width: 320);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
        sent.add(call);
        return switch (call.method) { 'state' => jsonEncode(raw), 'recordings' => '[]', _ => null };
      });
      expect(find.textContaining(l.backupNever), findsOneWidget);
      await t.tap(find.text(l.backupAll));
      await t.pump();
      final pick = sent.singleWhere((c) => c.method == 'backupPick');
      expect((pick.arguments as Map)['name'], endsWith('.zip'));

      raw = state(paired: true, up: true, lang: lang)..['backup'] = {'running': 'backup', 'done': 3, 'total': 12, 'lastMs': 0, 'result': null};
      await model.refresh();
      await t.pump();
      expect(find.text(l.backupRunning(3, 12)), findsOneWidget);
      expect(t.takeException(), isNull);

      raw = state(paired: true, up: true, lang: lang)
        ..['backup'] = {'running': '', 'done': 12, 'total': 12, 'lastMs': DateTime(2026, 12, 20).millisecondsSinceEpoch, 'result': {'ok': true, 'kind': 'backup', 'count': 12}};
      await model.refresh();
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      expect(find.text(l.backupDone(12)), findsOneWidget);
      expect(sent.where((c) => c.method == 'backupSeen').length, 1);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: after a restore Settings says how many recordings were added, or that the file was not a backup', (t) async {
      final l = lookupL(localeFor(lang));
      for (final (result, text) in [
        ({'ok': true, 'kind': 'restore', 'added': 4, 'skipped': 9}, l.restoreDone(4, 9)),
        ({'ok': false, 'kind': 'restore', 'why': 'notBackup'}, l.restoreNotBackup),
        ({'ok': false, 'kind': 'restore', 'why': 'failed'}, l.restoreFailed),
        ({'ok': false, 'kind': 'backup', 'why': 'failed'}, l.backupFailed),
      ]) {
        final raw = state(paired: true, up: true, lang: lang)..['backup'] = {'running': '', 'done': 0, 'total': 0, 'lastMs': 0, 'result': result};
        final model = await show(t, lang, raw, (m) => SettingsPage(model: m), scale: 1.3, width: 320);
        await t.pump(const Duration(milliseconds: 800));
        expect(find.text(text), findsOneWidget);
        expect(t.takeException(), isNull);
        await close(t, model);
      }
    });
  }

  /// What the Android side answers once some calls have transcripts.
  Future<void> answer(WidgetTester t, Map<String, dynamic> Function() raw,
      {Map<String, String> texts = const {}, Map<String, dynamic> notes = const {}, List<MethodCall>? sent}) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
      sent?.add(call);
      return switch (call.method) {
        'state' => jsonEncode(raw()),
        'recordings' => jsonEncode(recordings),
        'texts' => jsonEncode(texts),
        'topics' => jsonEncode({for (final e in notes.entries) e.key: (e.value as Map)['topic'] ?? ''}),
        'notes' => switch (notes[(call.arguments as Map)['key']]) { null => null, final n => jsonEncode(n) },
        'transcript' => switch (texts[(call.arguments as Map)['key']]) {
          'ok' => jsonEncode({
            'v': 1,
            'lines': [
              {'t': 0, 'd': 3000, 'text': 'Hey, it is Marko. Do you have a minute?'},
              {'t': 9000, 'd': 2000, 'text': 'Sure, go ahead.'},
              {'t': 36000, 'd': 4000, 'text': 'Bring the invoice, they want it signed.'},
            ],
          }),
          'empty' => jsonEncode({'v': 1, 'lines': []}),
          'failed' => jsonEncode({'v': 1, 'failed': true}),
          _ => null,
        },
        'searchText' => jsonEncode({
          'c': [
            {'t': 36000, 'text': 'Bring the invoice, they want it signed.'},
          ],
        }),
        _ => null,
      };
    });
  }

  /// The part about the notes and the language model.
  Map<String, dynamic> notesState(String model, {String current = '', double overall = 0, int waiting = 0, int missing = 0, String why = '', bool? on, bool unsupported = false}) => {
        'enabled': on ?? model == 'ready',
        'unsupported': unsupported,
        'current': current,
        'overall': overall,
        'waiting': waiting,
        'missing': missing,
        'model': {'state': model, 'name': 'Google Gemma 4 E2B', 'why': why, 'done': 288 * 1048576, 'total': 2481831936},
      };

  Map<String, dynamic> withText(String lang, {String model = 'ready', String current = '', double progress = 0, double overall = 0, int waiting = 0, int missing = 0, String why = '', bool on = true}) =>
      state(paired: true, up: true, lang: lang)
        ..['text'] = {
          'enabled': on,
          'unsupported': false,
          'current': current,
          'progress': progress,
          'overall': overall,
          'waiting': waiting,
          'missing': missing,
          'model': {'state': model, 'name': 'NVIDIA Parakeet TDT 0.6B v3', 'why': why, 'done': 288 * 1048576, 'total': 671607391},
        };

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    testWidgets('$lang: a call with a transcript carries its mark, one being written shows how far it is', (t) async {
      final model = await show(t, lang, withText(lang, current: 'b', progress: 0.4), (m) => HomePage(model: m), scale: 1.3, width: 320);
      await answer(t, () => withText(lang, current: 'b', progress: 0.4), texts: {'a': 'ok', 'c': 'empty'});
      await model.refresh();
      await t.pump();
      // Only the call with words in it; a call where no speech was found has no mark.
      expect(find.byTooltip(l.textTitle), findsOneWidget);
      expect(find.text(l.textWorking(40)), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: the search also finds what was said, and shows the line with its time', (t) async {
      final model = await show(t, lang, withText(lang), (m) => HomePage(model: m), scale: 1.3, width: 320);
      await answer(t, () => withText(lang), texts: {'a': 'ok', 'c': 'ok'});
      await model.refresh();
      await t.pump();
      await t.tap(find.byTooltip(l.search));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(l.searchHintText), findsOneWidget);
      await t.enterText(find.byType(TextField), 'invoice');
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 100));
      // No name or number has "invoice" in it: the call is there because of what was said.
      expect(find.text('+7 912 345-67-89'), findsOneWidget);
      expect(find.text(l.unknownNumber), findsNothing);
      expect(find.text('0:36'), findsOneWidget);
      expect(find.textContaining('invoice', findRichText: true), findsWidgets);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: the page of a call shows what was said, or says why there is nothing and what to do', (t) async {
      final rec = Api.parseRecordings(jsonEncode(recordings));
      Future<void> page(Map<String, dynamic> raw, Map<String, String> texts, String expected, {String? button}) async {
        final model = await show(t, lang, raw, (m) => CallPage(model: m, player: AudioPlayer(), onStar: (_) async {}, onDelete: (_) async => false, recording: rec.first), scale: 1.3, width: 320);
        await answer(t, () => raw, texts: texts);
        await model.refresh();
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(milliseconds: 100));
        expect(find.textContaining(expected), findsWidgets, reason: expected);
        if (button != null) expect(find.text(button), findsOneWidget, reason: button);
        expect(t.takeException(), isNull, reason: expected);
        await close(t, model);
      }

      await page(withText(lang), {'a': 'ok'}, 'Sure, go ahead.');
      await page(withText(lang), {'a': 'empty'}, l.textNone);
      await page(withText(lang), {'a': 'failed'}, l.textFailed, button: l.textRetry);
      await page(withText(lang), {}, l.textNotYet, button: l.textDo);
      await page(withText(lang, current: 'a', progress: 0.62), {}, l.textWorking(62));
      await page(withText(lang, model: 'missing', on: false), {}, l.textOff, button: l.textSetUp);
    });

    testWidgets('$lang: Settings shows every state of the speech model and of the queue', (t) async {
      final states = <(Map<String, dynamic>, String)>[
        (withText(lang, model: 'missing', on: false), l.speechMissing(640)),
        (withText(lang, model: 'downloading'), l.speechDownloading(288, 640)),
        (withText(lang, model: 'checking'), l.speechChecking),
        (withText(lang), l.speechReady),
        (withText(lang, missing: 23), l.textOlder(23)),
        (withText(lang, current: 'a', progress: 0.4, waiting: 5), l.textWaiting(5)),
        (withText(lang, model: 'failed', why: 'network'), l.speechFailedNetwork),
        (withText(lang, model: 'failed', why: 'space'), l.speechFailedSpace),
        (withText(lang, model: 'failed', why: 'damaged'), l.speechFailedDamaged),
      ];
      for (final (raw, text) in states) {
        final model = await show(t, lang, raw, (m) => SettingsPage(model: m), scale: 1.3, width: 320);
        expect(find.text(text), findsOneWidget, reason: text);
        expect(find.text('NVIDIA Parakeet TDT 0.6B v3'), findsOneWidget, reason: 'the model is named: $text');
        expect(t.takeException(), isNull, reason: text);
        await close(t, model);
      }
    });

    testWidgets('$lang: Settings shows one progress for the whole queue, not the one of the current call', (t) async {
      final model = await show(t, lang, withText(lang, current: 'a', progress: 0.9, overall: 0.25, waiting: 5), (m) => SettingsPage(model: m));
      expect(find.text(l.textWorking(25)), findsOneWidget);
      expect(find.text(l.textWorking(90)), findsNothing);
      expect(t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.25);
      await close(t, model);
    });

    testWidgets('$lang: Separate channels and Quality explain themselves when asked, and asking changes nothing', (t) async {
      final model = await show(t, lang, state(paired: true, up: true), (m) => SettingsPage(model: m), scale: 1.3, width: 320);
      expect(t.takeException(), isNull);
      for (final (name, text) in [(l.stereo, l.stereoInfo), (l.quality, l.qualityInfo)]) {
        final button = find.byTooltip(l.infoAbout(name));
        expect(t.getSize(find.ancestor(of: button, matching: find.byType(IconButton))).shortestSide, greaterThanOrEqualTo(48));
        await t.tap(button);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text(text), findsOneWidget);
        await t.tap(find.widgetWithText(TextButton, l.close));
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text(text), findsNothing);
      }
      expect(t.widget<Switch>(find.descendant(of: find.widgetWithText(ListTile, l.stereo), matching: find.byType(Switch))).value, isFalse);
      await close(t, model);
    });
  }

  testWidgets('Back closes the player, then the search, and only then leaves the app', (t) async {
    final model = await show(t, 'en', state(paired: true, up: true), (m) => HomePage(model: m));
    var left = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'SystemNavigator.pop') left++;
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    Future<void> back() async {
      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 400));
    }

    await t.tap(find.byTooltip('Search'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('+7 912 345-67-89'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(PlayerBar), findsOneWidget);
    await back();
    expect(find.byType(PlayerBar), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('+7 912 345-67-89'), findsOneWidget);
    expect(left, 0);
    await back();
    expect(find.byType(TextField), findsNothing);
    expect(left, 0);
    await back();
    expect(left, 1);
    await close(t, model);
  });

  const garage = {
    'topic': 'Car repair at the garage',
    'summary': 'The garage found a leak and gave a price.',
    'facts': ['Leak in the cooling system', 'About 180 euros'],
    'todo': ['Pick the car up on Thursday'],
    'open': ['Does the timing belt need changing?'],
  };

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    Future<AppModel> call(WidgetTester t, Map<String, dynamic> notesPart, {Map<String, dynamic> notes = const {}, List<MethodCall>? sent}) async {
      final raw = withText(lang)..['notes'] = notesPart;
      final model = await show(t, lang, raw, (m) => CallPage(model: m, player: AudioPlayer(), onStar: (_) async {}, onDelete: (_) async => false, recording: Recording(recordings.first)), scale: 1.3, width: 320);
      await answer(t, () => raw, texts: {'a': 'ok'}, notes: notes, sent: sent);
      await model.refresh();
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      return model;
    }

    testWidgets('$lang: the page of a call shows its notes above the transcript', (t) async {
      final model = await call(t, notesState('ready'), notes: {'a': garage});
      for (final text in ['Car repair at the garage', 'About 180 euros', 'Pick the car up on Thursday', 'Does the timing belt need changing?', l.notesFacts, l.notesTodo, l.notesOpen, l.notesNote]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(t.getTopLeft(find.text(l.notesNote)).dy, lessThan(t.getTopLeft(find.text(l.textTitle)).dy));
      expect(find.text('Sure, go ahead.'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: without notes the page offers them, says when they are being written, and is silent on a phone that cannot', (t) async {
      final sent = <MethodCall>[];
      var model = await call(t, notesState('ready'), sent: sent);
      await t.tap(find.widgetWithText(FilledButton, l.notesDo));
      await t.pump(const Duration(milliseconds: 100));
      expect(sent.singleWhere((c) => c.method == 'notesDo').arguments, {'key': 'a'});
      expect(find.text(l.textQueued), findsOneWidget);
      await close(t, model);
      model = await call(t, notesState('ready', current: 'a'));
      expect(find.text(l.busyStep(2, l.notesWorking)), findsOneWidget);
      await close(t, model);
      // The moment between the two steps offers nothing: the notes are on their way.
      model = await call(t, notesState('ready')..['queue'] = ['a']);
      expect(find.text(l.busyStep(2, l.notesWorking)), findsOneWidget);
      expect(find.text(l.notesDo), findsNothing);
      await close(t, model);
      model = await call(t, notesState('missing'));
      expect(find.text(l.notesSetUp), findsOneWidget);
      await close(t, model);
      model = await call(t, notesState('ready'), notes: {'a': {'failed': true}});
      expect(find.text(l.notesFailed), findsOneWidget);
      expect(find.text(l.textRetry), findsOneWidget);
      await close(t, model);
      model = await call(t, notesState('ready'), notes: {'a': <String, dynamic>{}});
      expect(find.text(l.notesNone), findsOneWidget);
      await close(t, model);
      model = await call(t, notesState('missing', unsupported: true));
      expect(find.text(l.notesTitle), findsNothing);
      expect(find.text('Sure, go ahead.'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: Settings names the language model in every state', (t) async {
      for (final (part, text) in [
        (notesState('missing'), l.speechMissing(2367)),
        (notesState('downloading'), l.speechDownloading(288, 2367)),
        (notesState('failed', why: 'space'), l.notesFailedSpace),
        (notesState('missing', unsupported: true), l.notesUnsupported),
        (notesState('ready', missing: 8), l.notesOlder(8)),
        (notesState('ready', current: 'a', waiting: 5, overall: 0.4), l.notesWaiting(5)),
      ]) {
        final model = await show(t, lang, withText(lang)..['notes'] = part, (m) => SettingsPage(model: m), scale: 1.3, width: 320);
        expect(find.text(text), findsOneWidget, reason: text);
        expect(find.text('Google Gemma 4 E2B'), findsOneWidget, reason: text);
        expect(t.takeException(), isNull);
        await close(t, model);
      }
    });
  }

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    testWidgets('$lang: a known number can be called back from the list and from the page of the call, an unknown one cannot', (t) async {
      final sent = <MethodCall>[];
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 200));
        }
      }

      var model = await show(t, lang, withText(lang), (m) => HomePage(model: m), scale: 1.3, width: 320);
      await answer(t, () => withText(lang), sent: sent);
      final menus = find.byType(PopupMenuButton<String>);
      await t.tap(menus.at(0));
      await settle();
      await t.tap(find.text(l.menuCall));
      await settle();
      expect(sent.singleWhere((c) => c.method == 'dial').arguments, {'number': '+381 60 1234567'});
      // The stand-in for the phone has no dialler: that is said, not passed over.
      await settle();
      expect(find.text(l.dialFailed), findsOneWidget);
      // The second recording has no number.
      await t.tap(menus.at(1));
      await settle();
      expect(find.text(l.delete), findsOneWidget);
      expect(find.text(l.menuCall), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, model);

      sent.clear();
      model = await show(t, lang, withText(lang), (m) => CallPage(model: m, player: AudioPlayer(), onStar: (_) async {}, onDelete: (_) async => false, recording: Recording(recordings.last)), scale: 1.3, width: 320);
      await answer(t, () => withText(lang), texts: {'c': 'ok'}, sent: sent);
      await t.tap(find.byTooltip(l.menuCall));
      await t.pump(const Duration(milliseconds: 200));
      expect(sent.singleWhere((c) => c.method == 'dial').arguments, {'number': '+7 912 345-67-89'});
      expect(t.takeException(), isNull);
      await close(t, model);
      model = await show(t, lang, withText(lang), (m) => CallPage(model: m, player: AudioPlayer(), onStar: (_) async {}, onDelete: (_) async => false, recording: Recording(recordings[1])), width: 320);
      expect(find.byTooltip(l.menuCall), findsNothing);
      await close(t, model);
    });
  }

  testWidgets('opening a transcript does not bring up the player bar of the list, and one that is open stays', (t) async {
    final model = await show(t, 'en', withText('en'), (m) => HomePage(model: m));
    await answer(t, () => withText('en'), texts: {'a': 'ok'});
    await model.refresh();
    await t.pump();
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    // From the list to the transcript and back: no bar.
    await t.tap(find.byTooltip('Transcript'));
    await settle();
    expect(find.byType(CallPage), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle();
    expect(find.byType(CallPage), findsNothing);
    expect(find.byType(PlayerBar), findsNothing);

    // Tapping the recording itself brings the bar, and it is still there after a look at the transcript.
    await t.tap(find.textContaining('Aleksandar'));
    await settle();
    expect(find.byType(PlayerBar), findsOneWidget);
    await t.tap(find.byTooltip('Transcript').first);
    await settle();
    await t.binding.handlePopRoute();
    await settle();
    expect(find.byType(PlayerBar), findsOneWidget);
    await close(t, model);
  });

  testWidgets('the notification about a finished transcript opens the page of that call, the one about a saved call its player', (t) async {
    for (final page in [true, false]) {
      final raw = withText('en')
        ..['open'] = recordings.first['startMs']
        ..['openPage'] = page;
      final model = await show(t, 'en', withText('en'), (m) => HomePage(model: m));
      await answer(t, () => raw, texts: {'a': 'ok'});
      await model.refresh();
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.byType(CallPage), page ? findsOneWidget : findsNothing);
      if (!page) expect(find.byType(PlayerBar), findsOneWidget);
      await close(t, model);
    }
  });

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    testWidgets('$lang: a call that was just saved says at once that it is being transcribed, then that notes are written', (t) async {
      for (final (raw, text, bar) in [
        (withText(lang, waiting: 1)..['text']['queue'] = ['b'], l.textWorking(0), null),
        // With notes to follow it is one piece of work in two steps.
        (withText(lang, current: 'b', progress: 0.4)..['notes'] = notesState('ready'), l.busyStep(1, l.textWorking(40)), 0.4),
        (withText(lang)..['notes'] = (notesState('ready')..['queue'] = ['b']), l.busyStep(2, l.notesWorking), 1.0),
        (withText(lang, current: 'b', progress: 0.4)..['text']['queue'] = ['b', 'c'], l.textWorking(40), 0.4),
        (withText(lang)..['notes'] = notesState('ready', current: 'b'), l.busyStep(2, l.notesWorking), 1.0),
      ]) {
        final model = await show(t, lang, raw, (m) => HomePage(model: m), scale: 1.3, width: 320);
        expect(find.text(text), findsOneWidget, reason: text);
        expect(t.widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).first.value, bar);
        expect(t.takeException(), isNull);
        await close(t, model);
      }
    });

    testWidgets('$lang: a call whose text is ready says so until its page has been opened', (t) async {
      final sent = <MethodCall>[];
      var ready = ['a', 'c'];
      Map<String, dynamic> raw() => withText(lang)
        ..['notes'] = notesState('ready')
        ..['ready'] = ready;
      final model = await show(t, lang, raw(), (m) => HomePage(model: m), scale: 1.3, width: 320);
      await answer(t, raw, texts: {'a': 'ok', 'c': 'ok'}, notes: {'a': garage}, sent: sent);
      await model.refresh();
      await t.pump();
      expect(find.text(l.readyBoth), findsOneWidget);
      expect(find.text(l.readyText), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.byTooltip(l.textTitle).first);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(sent.where((c) => c.method == 'seen').map((c) => c.arguments).toSet().single, {'key': 'a'});
      ready = ['c'];
      await model.refresh();
      await t.binding.handlePopRoute();
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.text(l.readyBoth), findsNothing);
      expect(find.text(l.readyText), findsOneWidget);
      await close(t, model);
    });

    testWidgets('$lang: a recording with separate channels shows who said what, and can be transcribed again', (t) async {
      final sent = <MethodCall>[];
      final raw = withText(lang);
      final model = await show(t, lang, raw, (m) => CallPage(model: m, player: AudioPlayer(), onStar: (_) async {}, onDelete: (_) async => false, recording: Recording(recordings.last)), scale: 1.3, width: 320);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
        sent.add(call);
        return switch (call.method) {
          'state' => jsonEncode(raw),
          'texts' => '{"c":"ok"}',
          'transcript' => '{"lines":[{"t":0,"d":900,"text":"Hello.","who":2},{"t":1000,"d":900,"text":"How much is it?","who":1},{"t":2000,"d":900,"text":"Really?","who":1}]}',
          _ => null,
        };
      });
      await model.refresh();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(l.textYou), findsOneWidget);
      // The other person goes by the name or number of the call: in the player and over the line.
      expect(find.text('+7 912 345-67-89'), findsNWidgets(2));
      await t.tap(find.byTooltip(l.textAgain));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(l.textAgainWarning), findsOneWidget);
      expect(sent.where((c) => c.method == 'transcribe'), isEmpty);
      await t.tap(find.text(l.textAgain));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(sent.singleWhere((c) => c.method == 'transcribe').arguments, {'key': 'c'});
      expect(t.takeException(), isNull);
      await close(t, model);
    });
  }

  testWidgets('the list shows what a call was about, and the search finds it', (t) async {
    final raw = withText('en')..['notes'] = notesState('ready');
    final model = await show(t, 'en', raw, (m) => HomePage(model: m), scale: 1.3, width: 320);
    await answer(t, () => raw, texts: {'a': 'ok', 'b': 'ok'}, notes: {'b': garage});
    await model.refresh();
    await t.pump();
    expect(find.text('Car repair at the garage'), findsOneWidget);
    await t.tap(find.byTooltip('Search'));
    await t.pump(const Duration(milliseconds: 300));
    await t.enterText(find.byType(TextField), 'garage repair');
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Unknown number'), findsOneWidget);
    expect(find.textContaining('Aleksandar'), findsNothing);
    expect(t.takeException(), isNull);
    await close(t, model);
  });

  testWidgets('turning notes on asks before the download, and only then starts it', (t) async {
    final sent = <MethodCall>[];
    final raw = withText('en')..['notes'] = notesState('missing');
    final model = await show(t, 'en', raw, (m) => SettingsPage(model: m));
    await answer(t, () => raw, sent: sent);
    await t.tap(find.text('Write notes of calls'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Download the language model?'), findsOneWidget);
    expect(sent.where((c) => c.method == 'notesStart' || c.method == 'setPref'), isEmpty);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Download')));
    await t.pump(const Duration(milliseconds: 300));
    expect(sent.where((c) => c.method == 'notesStart').length, 1);
    expect(sent.singleWhere((c) => c.method == 'setPref').arguments, {'key': 'notes', 'value': true});
    await close(t, model);
  });

  testWidgets('turning transcripts on asks before the download, and only then starts it', (t) async {
    final sent = <MethodCall>[];
    final model = await show(t, 'en', withText('en', model: 'missing', on: false), (m) => SettingsPage(model: m));
    await answer(t, () => withText('en', model: 'missing', on: false), sent: sent);
    await t.tap(find.text('Transcribe calls'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Download the speech model?'), findsOneWidget);
    expect(find.textContaining('640 MB'), findsWidgets);
    expect(sent.where((c) => c.method == 'speechStart' || c.method == 'setPref'), isEmpty);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Download')));
    await t.pump(const Duration(milliseconds: 300));
    expect(sent.where((c) => c.method == 'speechStart').length, 1);
    expect(sent.singleWhere((c) => c.method == 'setPref').arguments, {'key': 'text', 'value': true});
    await close(t, model);
  });

  /// Recording works and the test call is behind: the steps that are left.
  Map<String, dynamic> after(String lang, {String maker = 'google', bool keepDone = false, bool keepSkipped = false, bool textSkipped = false, String model = 'missing', String notes = 'missing'}) =>
      state(paired: true, up: true, callOk: true, lang: lang, maker: maker, keepDone: keepDone, keepSkipped: keepSkipped, textSkipped: textSkipped)
        ..['notes'] = notesState(notes)
        ..['text'] = {
          'enabled': model == 'ready',
          'unsupported': false,
          'current': '',
          'progress': 0,
          'waiting': 0,
          'missing': 0,
          'model': {'name': 'NVIDIA Parakeet TDT 0.6B v3', 'state': model, 'why': '', 'done': 288 * 1048576, 'total': 671607391},
        };

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    testWidgets('$lang: after the test call the next step is open, and the only way out is a quiet link', (t) async {
      final model = await show(t, lang, after(lang, maker: 'honor'), (m) => SetupPage(model: m), scale: 1.3, width: 320, recs: []);
      expect(find.text(l.doneTitle), findsOneWidget);
      expect(find.text(l.stepOf(6, 6)), findsOneWidget);
      expect(find.text(l.keepHonor), findsOneWidget);
      expect(find.text(l.s7Why), findsOneWidget);
      // The step's own button is the filled one; leaving is plain text, and the big button is not there yet.
      expect(find.widgetWithText(FilledButton, l.openAppLaunch), findsOneWidget);
      expect(find.text(l.toRecordings), findsNothing);
      expect(find.widgetWithText(TextButton, l.setupLater), findsOneWidget);
      expect(find.widgetWithText(TextButton, l.s7Skip), findsOneWidget);
      // The transcripts step waits below, closed.
      expect(find.text(l.s8Title), findsOneWidget);
      expect(find.text(l.s8Waits), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: the transcripts step says what it costs, that it is private and optional, and offers the download', (t) async {
      final model = await show(t, lang, after(lang, keepDone: true), (m) => SetupPage(model: m), scale: 1.3, width: 320, recs: []);
      expect(find.text(l.stepOptional), findsOneWidget);
      for (final text in [l.s8Text, l.s8What(640), l.s8Model('NVIDIA Parakeet TDT 0.6B v3'), l.s8Free, l.s8Private, l.s8Optional, l.s8Languages]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.widgetWithText(FilledButton, l.s8Button(640)), findsOneWidget);
      expect(find.widgetWithText(TextButton, l.s8Skip), findsOneWidget);
      expect(find.text(l.toRecordings), findsNothing);
      expect(find.text(l.s7Done), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: while the speech model downloads the step shows how far it is', (t) async {
      final model = await show(t, lang, after(lang, keepDone: true, model: 'downloading'), (m) => SetupPage(model: m), scale: 1.3, width: 320, recs: []);
      expect(find.text(l.speechDownloading(288, 640)), findsOneWidget);
      expect(find.text(l.cancel), findsOneWidget);
      expect(find.text(l.s8Skip), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: the notes step names the second model, says what it costs and what it is for', (t) async {
      final model = await show(t, lang, after(lang, keepDone: true, model: 'ready'), (m) => SetupPage(model: m), scale: 1.3, width: 320, recs: []);
      expect(find.text(l.stepOptional), findsOneWidget);
      for (final text in [l.s9Text, l.s9What(2367), l.s8Model('Google Gemma 4 E2B'), l.s8Free, l.s8Private, l.s8Optional, l.s9Mistakes]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.widgetWithText(FilledButton, l.s8Button(2367)), findsOneWidget);
      expect(find.widgetWithText(TextButton, l.s8Skip), findsOneWidget);
      expect(find.text(l.toRecordings), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: with all steps done or left for later the setup ends, and a step left for later can be opened again', (t) async {
      final model = await show(t, lang, after(lang, keepSkipped: true, model: 'ready', notes: 'ready'), (m) => SetupPage(model: m), scale: 1.3, width: 320, recs: []);
      expect(find.widgetWithText(FilledButton, l.toRecordings), findsOneWidget);
      expect(find.text(l.setupLater), findsNothing);
      expect(find.text(l.s7Skipped), findsOneWidget);
      expect(find.text(l.s8Done), findsOneWidget);
      expect(find.text(l.s9Done), findsOneWidget);
      expect(find.widgetWithText(TextButton, l.stepReopen), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });

    testWidgets('$lang: the main screen keeps the way back to a setup that is not finished', (t) async {
      final model = await show(t, lang, after(lang), (m) => HomePage(model: m), scale: 1.3, width: 320);
      expect(find.text(l.setupUnfinished), findsOneWidget);
      expect(find.text(l.nextKeepTitle), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, l.setupContinue));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.text(l.stepOf(6, 6)), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, model);
    });
  }

  testWidgets('the main screen has no reminder once both steps are done or left for later', (t) async {
    final model = await show(t, 'en', after('en', keepDone: true, textSkipped: true), (m) => HomePage(model: m));
    expect(find.byType(SetupReminder), findsNothing);
    await close(t, model);
  });

  testWidgets('the buttons of the last two steps do what they say', (t) async {
    final sent = <MethodCall>[];
    Future<void> at(Map<String, dynamic> raw, Future<void> Function() act) async {
      final model = await show(t, 'en', raw, (m) => SetupPage(model: m), recs: []);
      await answer(t, () => raw, sent: sent);
      sent.clear();
      await act();
      await t.pump(const Duration(milliseconds: 200));
      await close(t, model);
    }

    List<Object?> prefs() => [for (final c in sent.where((c) => c.method == 'setPref')) '${(c.arguments as Map)['key']}=${(c.arguments as Map)['value']}'];

    await at(after('en', maker: 'honor'), () => t.tap(find.text('Open “App launch”')));
    expect(sent.singleWhere((c) => c.method == 'fix').arguments, {'what': 'autoLaunch'});
    await at(after('en'), () => t.tap(find.text('Open the app settings')));
    expect(sent.singleWhere((c) => c.method == 'fix').arguments, {'what': 'appSettings'});
    await at(after('en'), () => t.tap(find.text('I have done this')));
    expect(prefs(), ['keepDone=true']);
    await at(after('en'), () => t.tap(find.text('Skip this step')));
    expect(prefs(), ['keepSkipped=true']);
    await at(after('en', keepDone: true), () => t.tap(find.text('Download 640 MB')));
    expect(prefs(), ['text=true']);
    expect(sent.where((c) => c.method == 'speechStart').length, 1);
    await at(after('en', keepDone: true), () => t.tap(find.text('Not now')));
    expect(prefs(), ['textSkipped=true']);
    await at(after('en', keepSkipped: true, textSkipped: true), () => t.tap(find.text('Do this step now').first));
    expect(prefs(), ['keepSkipped=false']);
  });

  test('a search word marks its letters in the line, whatever their case', () {
    final spans = markWords('Bring the Invoice, the invoice.', 'invoice', const TextStyle(fontWeight: FontWeight.w700));
    expect([for (final s in spans) (s as TextSpan).text], ['Bring the ', 'Invoice', ', the ', 'invoice', '.']);
    expect([for (final s in spans) (s as TextSpan).style != null], [false, true, false, true, false]);
    expect(markWords('', 'x', null), isEmpty);
    // Typed without the marks of the letters, as on most keyboards.
    expect([for (final s in markWords('I ponesi Račun.', 'racun', const TextStyle())) (s as TextSpan).text], ['I ponesi ', 'Račun', '.']);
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
