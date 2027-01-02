import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:callrec/api.dart';
import 'package:callrec/home.dart';
import 'package:callrec/l10n/l.dart';
import 'package:callrec/lang.dart';
import 'package:callrec/lang_codes.dart';
import 'package:callrec/look.dart';
import 'package:callrec/settings.dart';
import 'package:callrec/update.dart';
import 'package:callrec/update_info.dart';
import 'package:callrec/update_place.dart';
import 'package:callrec/update_private.dart';
import 'package:callrec/updater.dart';
import 'package:callrec/version.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../tool/update_file.dart' show newsOf, versionOf;

/// A storage that answers each code as the test says, and counts the questions.
class _Storage extends PrivateSource {
  _Storage(this.answers) : super(place: 'https://storage.invalid/');
  final Map<String, PlaceLook> answers;
  final asked = <String>[];

  /// While this is there, the storage takes its time with an answer.
  Completer<void>? slow;

  @override
  Future<PlaceLook> look(String code) async {
    asked.add(code);
    await slow?.future;
    return answers[code] ?? const PlaceLook(PlaceAnswer.noFile);
  }
}

void main() {
  setUpAll(initializeDateFormatting);
  final published = UpdateInfo(
    version: '9.0.0',
    build: 900,
    files: {'android': UpdateFile(name: 'CallRecorder.apk', bytes: 36 * 1048576, sha256: 'a' * 64)},
    news: {
      for (final code in kLanguageCodes) code: ['A line of news in $code', 'long words ' * 10],
    },
  );

  Map<String, dynamic> state(String lang, {Map<String, dynamic> more = const {}}) => {
    'armed': true,
    'code': 'armed',
    'kind': '',
    'title': 'Ready',
    'detail': '',
    'inCall': false,
    'lang': lang,
    'langNow': lang,
    'version': '1.7.0 (19)',
    'dir': '/storage/emulated/0/Recordings/CallRecorder',
    'link': {'paired': true, 'everPaired': true, 'callOk': true},
    'perms': <String, dynamic>{},
    'prefs': {'enabled': true, 'autoUpdate': true, 'updateCheckedAt': '', 'updateOffered': ''},
    ...more,
  };

  /// The app with an updater that finds [found]. [log] gets what was asked of the Android side.
  Future<(AppModel, Updater)> show(
    WidgetTester t,
    String lang,
    Map<String, dynamic> raw, {
    UpdateInfo? found,
    required List<MethodCall> log,
    Widget Function(AppModel)? page,
    bool arrives = true,
    double scale = 1.3,
    PrivateSource? storage,
    void Function(UpdateCodes)? codes,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
      log.add(call);
      if (call.method == 'setPref') (raw['prefs'] as Map)[(call.arguments as Map)['key']] = (call.arguments as Map)['value'];
      return switch (call.method) {
        'state' => jsonEncode(raw),
        'recordings' => '[]',
        'texts' || 'topics' => '{}',
        'installUpdate' => true,
        _ => null,
      };
    });
    final model = AppModel();
    final real = makeUpdater(model);
    final sources = UpdateSources(private: storage, code: () => readCode(model.health?.prefs['updateCode']));
    final code = UpdateCodes(model, sources);
    addTearDown(code.dispose);
    codes?.call(code);
    final updater = Updater(
      system: real.system,
      latest: () async {
        // As the app does it: the storage is asked along, and its answer is what the version is.
        final stored = await sources.latest();
        return stored ?? found;
      },
      download: (info, file, {progress, stopped}) async {
        progress?.call(file.bytes ~/ 2);
        await Future<void>.delayed(const Duration(milliseconds: 500));
        return arrives ? File('/cache/update/CallRecorder.apk') : null;
      },
      install: real.install,
      enabled: real.enabled,
      checkedAt: real.checkedAt,
      saveChecked: real.saveChecked,
      offered: real.offered,
      saveOffered: real.saveOffered,
      busy: real.busy,
      takeAtOnce: real.takeAtOnce,
      now: () => DateTime.now(),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        locale: localeFor(lang),
        supportedLocales: [for (final code in languages.keys) localeFor(code)],
        localizationsDelegates: L.localizationsDelegates,
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: UpdateScope(updater: updater, codes: code, child: child!),
        ),
        home: UpdateHost(model: model, updater: updater, child: page == null ? const Scaffold() : page(model)),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    return (model, updater);
  }

  Future<void> close(WidgetTester t, (AppModel, Updater) app) async {
    await t.pumpWidget(const SizedBox());
    app.$2.dispose();
    app.$1.dispose();
    await t.pump(const Duration(seconds: 1));
  }

  /// Until a pop-up that is closing has gone.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// The buttons do nothing in the moment after they have changed; that clock is a real one.
  Future<void> wait(WidgetTester t) => t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 420)));

  test('the version in the code is the one in the pubspec, and it says what is new', () {
    expect(versionOf(File('pubspec.yaml')), (kAppVersion, kAppBuild));
    expect(newsOf(File('../tool/whats_new.json'), kAppVersion).keys, kLanguageCodes);
    expect(kLanguageCodes.toSet(), languages.keys.toSet());
  });

  test('what the app remembers about the last question is read back, and nonsense is nothing', () {
    expect(offeredFrom('20|1798281018028'), (20, DateTime.fromMillisecondsSinceEpoch(1798281018028)));
    for (final bad in [null, '', '20', '20|', 'x|1', 5]) {
      expect(offeredFrom(bad), isNull, reason: '$bad');
    }
  });

  test('an update waits for a call, for a text being written, for a download and for a backup', () {
    Health h(Map<String, dynamic> more) => Health(state('en', more: more));
    expect(mustNotUpdate(null), isTrue);
    expect(mustNotUpdate(h({})), isFalse);
    for (final more in <Map<String, dynamic>>[
      {'inCall': true},
      {
        'helper': {'recording': true},
      },
      {
        'text': {'current': 'a'},
      },
      {
        'notes': {'current': 'a'},
      },
      {
        'text': {
          'model': {'state': 'downloading'},
        },
      },
      {
        'backup': {'running': 'backup'},
      },
    ]) {
      expect(mustNotUpdate(h(more)), isTrue, reason: '$more');
    }
  });

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    testWidgets('$lang: a new version is offered with what is new in it, fetched, and handed to Android', (t) async {
      final log = <MethodCall>[];
      final app = await show(t, lang, state(lang), found: published, log: log);
      expect(find.text(l.updateTitle), findsOneWidget);
      expect(find.text(l.updateText('9.0.0', kAppVersion)), findsOneWidget);
      expect(find.text('A line of news in $lang'), findsOneWidget);
      expect(t.takeException(), isNull);
      await wait(t);
      await t.tap(find.text(l.updateYes));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(l.updateBytes('18', '36')), findsOneWidget);
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 100));
      expect(log.singleWhere((c) => c.method == 'installUpdate').arguments, {'path': '/cache/update/CallRecorder.apk'});
      expect(find.text(l.updateInstalling), findsOneWidget);
      expect(t.takeException(), isNull);
      // The user said no to Android: the pop-up goes.
      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        'callrec',
        const StandardMethodCodec().encodeMethodCall(const MethodCall('updateEnded', true)),
        (_) {},
      );
      await settle(t);
      expect(find.byType(UpdateDialog), findsNothing);
      await close(t, app);
    });

    test('$lang: the question names the new version first', () {
      final text = l.updateText('9.0.0', '1.2.3');
      expect(text.indexOf('9.0.0'), lessThan(text.indexOf('1.2.3')));
    });

    testWidgets('$lang: after "Not now" the same version is not asked about again that day', (t) async {
      final log = <MethodCall>[];
      final raw = state(lang);
      var app = await show(t, lang, raw, found: published, log: log);
      await wait(t);
      await t.tap(find.text(l.updateNo));
      await settle(t);
      expect(find.byType(UpdateDialog), findsNothing);
      expect((raw['prefs'] as Map)['updateOffered'], startsWith('900|'));
      await close(t, app);
      // Three hours later the app looks again, and keeps quiet.
      (raw['prefs'] as Map)['updateCheckedAt'] = '${DateTime.now().subtract(const Duration(hours: 3)).millisecondsSinceEpoch}';
      app = await show(t, lang, raw, found: published, log: log);
      expect(find.byType(UpdateDialog), findsNothing);
      await close(t, app);
    });

    testWidgets('$lang: Settings looks when asked: nothing newer, no answer, or the question', (t) async {
      for (final (found, says) in [
        (UpdateInfo(version: kAppVersion, build: kAppBuild, files: published.files), l.updateLatest),
        (null, l.updateCant),
        (published, null),
      ]) {
        final app = await show(
          t,
          lang,
          state(
            lang,
            more: {
              'prefs': {'enabled': true, 'autoUpdate': false},
            },
          ),
          found: found,
          log: [],
          page: (m) => SettingsPage(model: m),
        );
        expect(find.byType(UpdateDialog), findsNothing);
        await t.scrollUntilVisible(find.text(l.updateCheck), 300, scrollable: find.byType(Scrollable).first);
        await t.ensureVisible(find.text(l.updateCheck));
        await t.pump();
        await t.tap(find.text(l.updateCheck));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(milliseconds: 300));
        if (says != null) {
          expect(find.textContaining(l.updateHave(kAppVersion)), findsOneWidget);
          expect(find.textContaining(says), findsOneWidget);
        } else {
          expect(find.text(l.updateTitle), findsOneWidget);
        }
        expect(t.takeException(), isNull);
        await close(t, app);
      }
    });
  }

  testWidgets('a download that did not arrive as it was signed changes nothing and says so', (t) async {
    final l = lookupL(localeFor('en'));
    final log = <MethodCall>[];
    final app = await show(t, 'en', state('en'), found: published, log: log, arrives: false);
    await wait(t);
    await t.tap(find.text(l.updateYes));
    await t.pump(const Duration(milliseconds: 700));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text(l.updateFailed), findsOneWidget);
    expect(log.where((c) => c.method == 'installUpdate'), isEmpty);
    await close(t, app);
  });

  testWidgets('nobody is asked in the middle of the first setup or with the switch off', (t) async {
    for (final more in <Map<String, dynamic>>[
      {
        'armed': false,
        'code': 'not_paired',
        'link': {'paired': false, 'everPaired': false},
      },
      {
        'prefs': {'enabled': true, 'autoUpdate': false},
      },
    ]) {
      final app = await show(
        t,
        'en',
        state('en', more: more),
        found: published,
        log: [],
      );
      expect(find.byType(UpdateDialog), findsNothing, reason: '$more');
      await close(t, app);
    }
  });

  const code = 'K7QDM2XP9RTAHV4C';
  final same = UpdateInfo(version: kAppVersion, build: kAppBuild, files: published.files);

  Future<void> toRow(WidgetTester t, String title) async {
    await t.scrollUntilVisible(find.text(title), 300, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.text(title));
    await t.pump();
  }

  Future<void> type(WidgetTester t, L l, String text) async {
    await t.enterText(find.byType(TextField), text);
    await t.tap(find.text(l.updateCodeSave));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 300));
  }

  Iterable<Object?> saved(List<MethodCall> log, String key) =>
      log.where((c) => c.method == 'setPref' && (c.arguments as Map)['key'] == key).map((c) => (c.arguments as Map)['value']);

  testWidgets('an app without a storage has no row for a code and no reminder', (t) async {
    final l = lookupL(localeFor('en'));
    var app = await show(t, 'en', state('en'), log: [], page: (m) => SettingsPage(model: m));
    await toRow(t, l.updateCheck);
    expect(find.text(l.updateCode), findsNothing);
    await close(t, app);
    app = await show(t, 'en', state('en'), log: [], page: (m) => HomePage(model: m));
    expect(find.byType(UpdateCodeReminder), findsNothing);
    await close(t, app);
  });

  for (final lang in languages.keys) {
    final l = lookupL(localeFor(lang));

    testWidgets('$lang: the code is typed in Settings: what is no code, a code that does not fit, no connection, then the right one', (t) async {
      final log = <MethodCall>[];
      final storage = _Storage({code: PlaceLook(PlaceAnswer.found, same)});
      final app = await show(t, lang, state(lang), log: log, page: (m) => SettingsPage(model: m), storage: storage);
      await toRow(t, l.updateCode);
      expect(find.text(l.updateCodeNone), findsOneWidget);
      await t.tap(find.text(l.updateCode));
      await settle(t);
      expect(find.text(l.updateCodeAsk), findsOneWidget);
      expect(t.takeException(), isNull);

      await type(t, l, 'k7qd-m2xp');
      expect(find.text(l.updateCodeShape), findsOneWidget);
      expect(storage.asked, isEmpty, reason: 'what is no code is not sent anywhere');

      await type(t, l, 'K7QD-M2XP-9RTA-HV4D');
      expect(find.text(l.updateCodeWrong), findsOneWidget);
      expect(find.text(l.updateCodeShape), findsNothing);

      storage.answers['K7QDM2XP9RTAHV4E'] = const PlaceLook(PlaceAnswer.noAnswer);
      await type(t, l, 'K7QD-M2XP-9RTA-HV4E');
      expect(find.text(l.updateCodeOffline), findsOneWidget);
      expect(saved(log, 'updateCode'), isEmpty, reason: 'only a code that fits is kept');
      expect(t.takeException(), isNull);

      await type(t, l, ' k7qd m2xp\n9rta hv4c ');
      await settle(t);
      expect(find.text(l.updateCodeAsk), findsNothing, reason: 'the dialog has gone');
      expect(saved(log, 'updateCode'), [code]);
      expect(find.text(l.updateCodeAccepted), findsOneWidget);
      expect(find.text(l.updateCodeOn), findsOneWidget);
      expect(find.text(l.updateCodeNone), findsNothing);
      // The app looked for a version at once, with the new code.
      expect(storage.asked.where((c) => c == code).length, 2);
      expect(find.textContaining(l.updateLatest), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, app);
    });

    testWidgets('$lang: a code that fits brings the question about a newer version at once', (t) async {
      final storage = _Storage({code: PlaceLook(PlaceAnswer.found, published)});
      final app = await show(t, lang, state(lang, more: {'prefs': <String, dynamic>{'enabled': true, 'autoUpdate': false}}), log: [], page: (m) => SettingsPage(model: m), storage: storage);
      await toRow(t, l.updateCode);
      await t.tap(find.text(l.updateCode));
      await settle(t);
      await type(t, l, code);
      await settle(t);
      expect(find.text(l.updateTitle), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, app);
    });

    testWidgets('$lang: Settings says so when the saved code no longer works, and another can be typed', (t) async {
      final log = <MethodCall>[];
      final storage = _Storage({});
      final app = await show(
        t,
        lang,
        state(lang, more: {'prefs': {'enabled': true, 'autoUpdate': true, 'updateCheckedAt': '', 'updateOffered': '', 'updateCode': code}}),
        log: log,
        page: (m) => SettingsPage(model: m),
        storage: storage,
      );
      await toRow(t, l.updateCode);
      expect(storage.asked, [code], reason: 'the check the app makes by itself asked with the saved code');
      expect(find.text(l.updateCodeOld), findsOneWidget);
      expect(find.text(l.updateCodeOn), findsNothing);
      expect(t.takeException(), isNull);

      storage.answers['K7QDM2XP9RTAHV4D'] = PlaceLook(PlaceAnswer.found, same);
      await t.tap(find.text(l.updateCode));
      await settle(t);
      expect(find.byType(TextField), findsOneWidget);
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty, reason: 'the saved code is not shown');
      await type(t, l, 'K7QD-M2XP-9RTA-HV4D');
      await settle(t);
      expect(saved(log, 'updateCode'), ['K7QDM2XP9RTAHV4D']);
      expect(find.text(l.updateCodeOn), findsOneWidget);
      expect(find.text(l.updateCodeOld), findsNothing);
      await close(t, app);
    });

    testWidgets('$lang: the list of calls reminds of the code until it is typed or the reminder is closed', (t) async {
      final log = <MethodCall>[];
      final storage = _Storage({code: PlaceLook(PlaceAnswer.found, same)});
      var app = await show(t, lang, state(lang), log: log, page: (m) => HomePage(model: m), storage: storage);
      expect(find.text(l.updateCodeHint), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text(l.updateCodeEnter));
      await settle(t);
      expect(find.text(l.updateCodeAsk), findsOneWidget);
      await type(t, l, code);
      await settle(t);
      expect(saved(log, 'updateCode'), [code]);
      expect(find.text(l.updateCodeHint), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, app);

      log.clear();
      app = await show(t, lang, state(lang), log: log, page: (m) => HomePage(model: m), storage: storage);
      await t.tap(find.descendant(of: find.byType(UpdateCodeReminder), matching: find.byTooltip(l.close)));
      await settle(t);
      expect(saved(log, 'updateCodeHintClosed'), [true]);
      expect(find.text(l.updateCodeHint), findsNothing);
      await close(t, app);
    });
  }

  testWidgets('while the storage is being asked the dialog stays, whatever is tapped: its answer is shown in it', (t) async {
    final l = lookupL(localeFor('en'));
    final log = <MethodCall>[];
    final storage = _Storage({code: PlaceLook(PlaceAnswer.found, same)})..slow = Completer<void>();
    final app = await show(t, 'en', state('en'), log: log, page: (m) => SettingsPage(model: m), storage: storage);
    await toRow(t, l.updateCode);
    await t.tap(find.text(l.updateCode));
    await settle(t);
    await type(t, l, code);
    expect(find.text(l.updateChecking), findsOneWidget);
    await t.tapAt(const Offset(4, 4));
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text(l.updateCodeAsk), findsOneWidget);
    expect(t.widget<TextButton>(find.widgetWithText(TextButton, l.cancel)).onPressed, isNull);
    storage.slow!.complete();
    storage.slow = null;
    await settle(t);
    expect(find.text(l.updateCodeAsk), findsNothing);
    expect(saved(log, 'updateCode'), [code]);
    expect(find.text(l.updateCodeAccepted), findsOneWidget);
    await close(t, app);
  });

  testWidgets('no reminder with a code, after it was closed, or in the middle of the first setup', (t) async {
    final l = lookupL(localeFor('en'));
    for (final more in <Map<String, dynamic>>[
      {'prefs': {'enabled': true, 'autoUpdate': true, 'updateCode': code}},
      {'prefs': {'enabled': true, 'autoUpdate': true, 'updateCodeHintClosed': true}},
      {'armed': false, 'code': 'not_paired', 'link': {'paired': false, 'everPaired': false}},
    ]) {
      final app = await show(t, 'en', state('en', more: more), log: [], page: (m) => HomePage(model: m, openSetupFirst: false), storage: _Storage({}));
      expect(find.text(l.updateCodeHint), findsNothing, reason: '$more');
      await close(t, app);
    }
  });

  testWidgets('a code saved in a shape that is none counts as no code', (t) async {
    final l = lookupL(localeFor('en'));
    final storage = _Storage({});
    final app = await show(t, 'en', state('en', more: {'prefs': {'enabled': true, 'autoUpdate': true, 'updateCode': 'nonsense'}}), log: [], page: (m) => SettingsPage(model: m), storage: storage);
    await toRow(t, l.updateCode);
    expect(find.text(l.updateCodeNone), findsOneWidget);
    expect(storage.asked, isEmpty);
    await close(t, app);
  });
}
