import 'dart:convert';
import 'dart:io';

import 'package:callrec/api.dart';
import 'package:callrec/l10n/l.dart';
import 'package:callrec/lang.dart';
import 'package:callrec/lang_codes.dart';
import 'package:callrec/look.dart';
import 'package:callrec/settings.dart';
import 'package:callrec/update.dart';
import 'package:callrec/update_info.dart';
import 'package:callrec/updater.dart';
import 'package:callrec/version.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../tool/update_file.dart' show newsOf, versionOf;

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
    final updater = Updater(
      system: real.system,
      latest: () async => found,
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
          child: UpdateScope(updater: updater, child: child!),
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
}
