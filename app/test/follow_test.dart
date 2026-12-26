import 'dart:async';
import 'dart:convert';

import 'package:callrec/api.dart';
import 'package:callrec/call_page.dart';
import 'package:callrec/l10n/l.dart';
import 'package:callrec/lang.dart';
import 'package:callrec/look.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio/just_audio.dart';

/// A player that stands where the test puts it.
class TestPlayer extends AudioPlayer {
  final _at = StreamController<Duration>.broadcast();
  final _state = StreamController<PlayerState>.broadcast();
  Duration _pos = Duration.zero;
  bool _on = false;

  void moveTo(int seconds) => _at.add(_pos = Duration(seconds: seconds));

  @override
  Duration get position => _pos;
  @override
  Stream<Duration> get positionStream => _at.stream;
  @override
  bool get playing => _on;
  @override
  PlayerState get playerState => PlayerState(_on, ProcessingState.ready);
  @override
  Stream<PlayerState> get playerStateStream => _state.stream;
  @override
  Future<void> play() async => _state.add(PlayerState(_on = true, ProcessingState.ready));
  @override
  Future<void> pause() async => _state.add(PlayerState(_on = false, ProcessingState.ready));
  @override
  Future<void> seek(Duration? position, {int? index}) async => _at.add(_pos = position!);
}

/// 200 lines of uneven length, one every five seconds.
final lines = [
  for (var i = 0; i < 200; i++) {'t': i * 5000, 'd': 4000, 'text': 'Line $i. ${'More was said here. ' * (i % 7)}', 'who': i % 2 + 1},
];

void main() {
  setUpAll(() => initializeDateFormatting());
  final l = lookupL(localeFor('en'));
  late TestPlayer player;
  late AppModel model;
  var starred = false;
  final asked = <String>[];

  Future<void> open(WidgetTester t, {bool still = false, bool reader = false, bool notes = false, bool gone = true}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 800);
    addTearDown(t.view.reset);
    starred = false;
    asked.clear();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('callrec'), (call) async {
      return switch (call.method) {
        'recordings' => jsonEncode([
          {
            'key': 'a',
            'path': '/x/a.m4a',
            'file': 'a.m4a',
            'startMs': 1766600000000,
            'durMs': 1000000,
            'name': 'Ana',
            'number': '+381 60 1234567',
            'type': 1,
            'star': starred,
          },
        ]),
        'transcript' => jsonEncode({'state': 'ok', 'lines': lines}),
        'notes' =>
          notes
              ? jsonEncode({
                  'state': 'ok',
                  'topic': 'A long talk',
                  'summary': 'Many things. ' * 60,
                  'facts': [for (var i = 0; i < 12; i++) 'Fact number $i'],
                  'todo': [],
                  'open': [],
                })
              : null,
        _ => null,
      };
    });
    model = AppModel();
    await model.reload();
    player = TestPlayer();
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: const [Locale('en')],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still, accessibleNavigation: reader),
          child: child!,
        ),
        home: const Text('list'),
      ),
    );
    final recording = model.recordings.first;
    unawaited(
      t
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute(
              builder: (_) => CallPage(
                model: model,
                player: player,
                recording: recording,
                onStar: (r) async {
                  starred = !r.star;
                  await model.reload();
                },
                onDelete: (r) async {
                  asked.add(r.key);
                  return gone;
                },
              ),
            ),
          ),
    );
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 45; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    model.dispose();
  }

  Finder line(int i) => find.textContaining('Line $i. ').hitTestable();
  final button = find.widgetWithText(FilledButton, l.textFollow);

  testWidgets('the line being said stays on the screen through the whole call', (t) async {
    await open(t);
    await player.play();
    for (var i = 0; i < 60; i++) {
      player.moveTo(i * 5 + 1);
      await settle(t);
      expect(line(i), findsOneWidget, reason: 'line $i');
    }
    expect(button, findsNothing);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('a far jump along the bar brings that line, forward and back, to both ends', (t) async {
    await open(t);
    await player.play();
    player.moveTo(1);
    for (final i in [150, 20, 199, 0, 90]) {
      player.moveTo(i * 5 + 1);
      await settle(t);
      expect(line(i), findsOneWidget, reason: 'line $i');
    }
    await close(t);
  });

  testWidgets('scrolling away by hand is left alone; the button leads back and the text follows again', (t) async {
    await open(t);
    await player.play();
    player.moveTo(1);
    await settle(t);
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(t);
    final at = t.widget<ListView>(find.byType(ListView)).controller!.offset;
    expect(button, findsOneWidget);
    for (final i in [1, 2, 3]) {
      player.moveTo(i * 5 + 1);
      await settle(t);
    }
    expect(t.widget<ListView>(find.byType(ListView)).controller!.offset, at);
    await t.tap(button);
    await settle(t);
    expect(line(3), findsOneWidget);
    expect(button, findsNothing);
    player.moveTo(4 * 5 + 1);
    await settle(t);
    expect(line(4), findsOneWidget);
    await close(t);
  });

  testWidgets('somebody who reads the notes is not taken away from them', (t) async {
    await open(t, notes: true);
    expect(line(0), findsNothing);
    await player.play();
    player.moveTo(6);
    await settle(t);
    expect(find.text('A long talk').hitTestable(), findsOneWidget);
    await t.tap(button);
    await settle(t);
    expect(line(1), findsOneWidget);
    await close(t);
  });

  testWidgets('while nothing plays there is no button', (t) async {
    await open(t);
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await settle(t);
    expect(button, findsNothing);
    await close(t);
  });

  testWidgets('a tap on a line plays from it and goes on from there', (t) async {
    await open(t);
    await player.play();
    player.moveTo(1);
    await settle(t);
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await settle(t);
    final shown = [
      for (var i = 0; i < 200; i++)
        if (line(i).evaluate().isNotEmpty) i,
    ];
    await t.tap(line(shown[1]));
    await settle(t);
    expect(player.position, Duration(seconds: shown[1] * 5));
    expect(button, findsNothing);
    player.moveTo((shown[1] + 1) * 5 + 1);
    await settle(t);
    expect(line(shown[1] + 1), findsOneWidget);
    await close(t);
  });

  testWidgets('with animations removed the list is there at once', (t) async {
    await open(t, still: true);
    await player.play();
    player.moveTo(1);
    await t.pump();
    player.moveTo(12 * 5 + 1);
    for (var i = 0; i < 6; i++) {
      await t.pump();
    }
    expect(line(12), findsOneWidget);
    await close(t);
  });

  testWidgets('with a screen reader the list does not move by itself', (t) async {
    await open(t, reader: true);
    await player.play();
    player.moveTo(1);
    await settle(t);
    player.moveTo(40 * 5 + 1);
    await settle(t);
    expect(t.widget<ListView>(find.byType(ListView)).controller!.offset, 0);
    expect(button, findsOneWidget);
    await close(t);
  });

  testWidgets('the page of a call gives and removes the star', (t) async {
    await open(t);
    await t.tap(find.byTooltip(l.menuStar));
    await settle(t);
    expect(starred, true);
    expect(find.byTooltip(l.menuUnstar), findsOneWidget);
    await t.tap(find.byTooltip(l.menuUnstar));
    await settle(t);
    expect(starred, false);
    expect(find.byTooltip(l.menuStar), findsOneWidget);
    await close(t);
  });

  testWidgets('a deleted recording takes its page with it, one that was kept does not', (t) async {
    await open(t, gone: false);
    await t.tap(find.byTooltip(l.delete));
    await settle(t);
    expect(asked, ['a']);
    expect(find.byType(CallPage), findsOneWidget);
    await close(t);
    await open(t);
    await t.tap(find.byTooltip(l.delete));
    await settle(t);
    expect(find.byType(CallPage), findsNothing);
    expect(find.text('list'), findsOneWidget);
    await close(t);
  });
}
