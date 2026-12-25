import 'package:callrec/api.dart';
import 'package:flutter_test/flutter_test.dart';

Health health({
  bool armed = false,
  String code = '',
  bool enabled = true,
  bool inCall = false,
  Map<String, dynamic>? session,
  bool recording = false,
  Map<String, dynamic>? perms,
}) =>
    Health({
      'armed': armed,
      'code': code,
      'inCall': inCall,
      'prefs': {'enabled': enabled},
      'helper': {'recording': recording, 'session': ?session},
      'perms': perms ?? {'notifications': true, 'callLog': true, 'overlay': true, 'allFiles': true, 'battery': true},
    });

void main() {
  test('armed and idle is ready, and needs no panel', () {
    final h = health(armed: true, code: 'armed');
    expect(h.status, StatusKind.ready);
    expect(h.needsPanel, false);
  });

  test('recording switched off is shown as off, with the panel that turns it on again', () {
    final h = health(enabled: false, code: 'off');
    expect(h.status, StatusKind.off);
    expect(h.needsPanel, true);
  });

  test('a phone that was never set up is setting up, a lost pairing is not', () {
    expect(Health({'code': 'not_paired', 'link': {'everPaired': false}}).settingUp, true);
    expect(Health({'code': 'not_paired', 'link': {'everPaired': true}}).settingUp, false);
    expect(Health({'code': 'helper_down', 'link': {'everPaired': true}}).settingUp, false);
  });

  test('the recorder starting is shown as starting, without a panel', () {
    expect(health(code: 'starting').status, StatusKind.starting);
    expect(health(code: 'checking').status, StatusKind.starting);
    expect(health(code: 'starting').needsPanel, false);
  });

  test('not connected to the phone is a problem and brings the panel', () {
    final h = health(code: 'not_paired');
    expect(h.status, StatusKind.problem);
    expect(h.needsPanel, true);
  });

  test('a call that is being recorded shows as recording, with the panel', () {
    final h = health(armed: true, code: 'armed', inCall: true, recording: true, session: {'hadAudio': true, 'silentMs': 0, 'recordedMs': 5000});
    expect(h.status, StatusKind.recording);
    expect(h.needsPanel, true);
  });

  test('a call with no audio arriving for a while is a problem', () {
    final h = health(armed: true, code: 'armed', inCall: true, recording: true, session: {'hadAudio': true, 'silentMs': 9000, 'recordedMs': 20000});
    expect(h.status, StatusKind.problem);
    expect(h.needsPanel, true);
  });

  test('the first seconds of a call count as recording, not as a problem', () {
    final h = health(armed: true, code: 'armed', inCall: true, session: {'hadAudio': false, 'recordedMs': 1000});
    expect(h.status, StatusKind.recording);
  });

  test('a call while recording is switched off stays off', () {
    expect(health(enabled: false, code: 'off', inCall: true).status, StatusKind.off);
  });
}
