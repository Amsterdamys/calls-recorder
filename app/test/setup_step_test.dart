import 'package:callrec/api.dart';
import 'package:flutter_test/flutter_test.dart';

Health health({
  bool dev = false,
  bool wifi = false,
  Object? debugging = false,
  bool paired = false,
  bool up = false,
}) =>
    Health({
      'helper': up ? {'build': 1} : null,
      'link': {'devOptions': dev, 'wifi': wifi, 'wirelessDebugging': debugging, 'paired': paired},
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

  test('a running recorder means setup is done, whatever the switches say', () {
    expect(setupStep(health(up: true)), SetupStep.done);
  });

  test('with the recorder running, the test call is the last step until a call was recorded', () {
    expect(setupStep(health(up: true), tested: false), SetupStep.test);
    expect(setupStep(health(up: true), tested: true), SetupStep.done);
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
}
