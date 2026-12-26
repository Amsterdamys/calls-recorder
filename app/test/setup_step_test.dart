import 'package:callrec/api.dart';
import 'package:flutter_test/flutter_test.dart';

Health health({
  bool dev = false,
  bool wifi = false,
  Object? debugging = false,
  bool paired = false,
  bool up = false,
  Map<String, dynamic> prefs = const {},
  String speech = 'missing',
  String notes = 'missing',
  bool noNotes = false,
}) =>
    Health({
      'helper': up ? {'build': 1} : null,
      'link': {'devOptions': dev, 'wifi': wifi, 'wirelessDebugging': debugging, 'paired': paired},
      'prefs': prefs,
      'text': {
        'model': {'state': speech},
      },
      'notes': {
        'unsupported': noNotes,
        'model': {'state': notes},
      },
    });

void main() {
  test('a fresh phone starts with Developer options', () {
    expect(setupStep(health()), SetupStep.developer);
  });

  test('with Developer options on, Wi-Fi is next', () {
    expect(setupStep(health(dev: true)), SetupStep.wifi);
  });

  test('on Wi-Fi with the switch off, Wireless debugging is next', () {
    expect(setupStep(health(dev: true, wifi: true)), SetupStep.debugging);
  });

  test('with Wireless debugging on, pairing is next', () {
    expect(setupStep(health(dev: true, wifi: true, debugging: true)), SetupStep.pair);
  });

  test('Wireless debugging being on proves that Developer options are on', () {
    expect(setupStep(health(wifi: true, debugging: true)), SetupStep.pair);
  });

  test('a phone that hides the switch stays on that step until the user says it is on', () {
    final h = health(dev: true, wifi: true, debugging: null);
    expect(setupStep(h), SetupStep.debugging);
    expect(setupStep(h, debuggingConfirmed: true), SetupStep.pair);
  });

  test('saying it is on does not skip a switch that is known to be off', () {
    expect(setupStep(health(dev: true, wifi: true), debuggingConfirmed: true), SetupStep.debugging);
  });

  test('once paired, only the start of the recorder is left', () {
    expect(setupStep(health(dev: true, wifi: true, debugging: true, paired: true)), SetupStep.start);
  });

  test('once paired, a switch that is off again does not send the user back', () {
    // After a restart the app turns Wireless debugging on by itself.
    expect(setupStep(health(dev: true, paired: true)), SetupStep.start);
  });

  test('a running recorder means the switches are behind us, whatever they say', () {
    expect(setupStep(health(up: true)).index, greaterThan(SetupStep.test.index));
  });

  test('with the recorder running, the test call is asked for until a call was recorded', () {
    expect(setupStep(health(up: true), tested: false), SetupStep.test);
    expect(setupStep(health(up: true), tested: true), SetupStep.keep);
  });

  test('after the test call: keeping the app alive, then transcripts, each until done or left for later', () {
    expect(setupStep(health(up: true)), SetupStep.keep);
    expect(setupStep(health(up: true, prefs: {'keepDone': true})), SetupStep.text);
    expect(setupStep(health(up: true, prefs: {'keepSkipped': true})), SetupStep.text);
    // While the speech model downloads the step stays open.
    expect(setupStep(health(up: true, prefs: {'keepDone': true}, speech: 'downloading')), SetupStep.text);
    expect(setupStep(health(up: true, prefs: {'keepDone': true}, speech: 'ready')), SetupStep.notes);
    expect(setupStep(health(up: true, prefs: {'keepDone': true, 'textSkipped': true})), SetupStep.done);
  });

  test('notes are offered once transcripts work, and on a phone that can write them', () {
    Health after({String notes = 'missing', bool noNotes = false, Map<String, dynamic> more = const {}}) =>
        health(up: true, prefs: {'keepDone': true, ...more}, speech: 'ready', notes: notes, noNotes: noNotes);
    expect(setupStep(after(notes: 'downloading')), SetupStep.notes);
    expect(setupStep(after(notes: 'ready')), SetupStep.done);
    expect(setupStep(after(more: {'notesSkipped': true})), SetupStep.done);
    expect(setupStep(after(noNotes: true)), SetupStep.done);
  });

  test('the main screen counts the steps that are left, and only once recording works', () {
    expect(health(up: true).setupLeft(tested: true), 2);
    expect(health(up: true, prefs: {'keepSkipped': true}).setupLeft(tested: true), 1);
    expect(health(up: true, prefs: {'keepDone': true}, speech: 'ready').setupLeft(tested: true), 1);
    expect(health(up: true, prefs: {'keepDone': true}, speech: 'ready', notes: 'ready').setupLeft(tested: true), 0);
    expect(health(up: true).setupLeft(tested: false), 0);
    expect(health().setupLeft(tested: true), 0);
  });

  test('a recorded call or a skipped test both count as tested', () {
    expect(Health({'link': {'callOk': true}}).tested, true);
    expect(Health({'prefs': {'testSkipped': true}}).tested, true);
    expect(Health({'link': {'callOk': false}, 'prefs': {}}).tested, false);
  });

  test('steps before the current one count as done, later ones do not', () {
    expect(SetupStep.developer.index < SetupStep.pair.index, true);
    expect(SetupStep.done.index > SetupStep.start.index, true);
  });

  test('only what the user does is counted: not the recorder that starts by itself, not the optional models', () {
    expect(ownSteps.length, 6);
    for (final s in [SetupStep.start, SetupStep.text, SetupStep.notes, SetupStep.done]) {
      expect(ownSteps.contains(s), false, reason: s.name);
    }
    // They keep the order in which they are done.
    expect([...ownSteps]..sort((a, b) => a.index.compareTo(b.index)), ownSteps);
  });
}
