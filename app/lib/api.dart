import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'l10n/l.dart';

class Recording {
  Recording(Map<String, dynamic> j)
    : key = j['key'] as String,
      path = j['path'] as String,
      file = j['file'] as String,
      start = DateTime.fromMillisecondsSinceEpoch(j['startMs'] as int),
      duration = Duration(milliseconds: (j['durMs'] as num?)?.toInt() ?? 0),
      size = (j['size'] as num?)?.toInt() ?? 0,
      number = (j['number'] as String?) ?? '',
      name = (j['name'] as String?) ?? '',
      type = (j['type'] as num?)?.toInt() ?? 0,
      star = j['star'] == true;

  final String key, path, file, number, name;
  final DateTime start;
  final Duration duration;
  final int size, type;
  bool star;

  /// The contact, or the number, or [unknown] when the call log gave neither.
  String titleOr(String unknown) => name.isNotEmpty ? name : (number.isNotEmpty ? number : unknown);
  bool get incoming => type == 1;
  bool get outgoing => type == 2;
}

enum Direction { all, incoming, outgoing }

/// What the list shows. A recording whose direction is not known is only under [Direction.all].
List<Recording> filterRecordings(List<Recording> all, {Direction direction = Direction.all, bool starredOnly = false, String query = ''}) {
  final q = query.trim().toLowerCase();
  final digits = q.replaceAll(' ', '');
  return all.where((r) {
    if (direction == Direction.incoming && !r.incoming) return false;
    if (direction == Direction.outgoing && !r.outgoing) return false;
    if (starredOnly && !r.star) return false;
    if (q.isEmpty) return true;
    return r.name.toLowerCase().contains(q) || r.number.replaceAll(' ', '').contains(digits);
  }).toList();
}

enum StatusKind { ready, recording, starting, off, problem }

/// The steps of the one-time setup, in the order they have to be done.
enum SetupStep { developer, wifi, debugging, pair, start, test, done }

/// The step the user has to do now. Earlier steps are done, later ones have to wait.
/// [debuggingConfirmed] is the user's word that Wireless debugging is on, for a phone that
/// does not let the app read that switch.
/// [tested] is true once a call has been recorded, or the user chose to skip the test call.
SetupStep setupStep(Health h, {bool debuggingConfirmed = false, bool tested = true}) {
  if (h.helperUp) return tested ? SetupStep.done : SetupStep.test;
  // After pairing the app turns the switches on by itself, so they are no longer the user's job.
  if (h.paired) return SetupStep.start;
  final debugging = h.link['wirelessDebugging'];
  if (h.link['devOptions'] != true && debugging != true) return SetupStep.developer;
  if (h.link['wifi'] != true) return SetupStep.wifi;
  if (debugging == false || (debugging == null && !debuggingConfirmed)) return SetupStep.debugging;
  return SetupStep.pair;
}

class Health {
  Health(this.raw);
  final Map<String, dynamic> raw;

  bool get armed => raw['armed'] == true;
  String get code => raw['code'] as String? ?? '';

  /// What would fix a recorder that is down: 'wifi', 'debugging', 'trust' or 'other'.
  String get kind => raw['kind'] as String? ?? '';

  /// The start time of the call that a notification asked to show, 0 when none.
  int get open => (raw['open'] as num?)?.toInt() ?? 0;

  /// The Android version of the phone, as its API level.
  int get sdk => (raw['sdk'] as num?)?.toInt() ?? 0;
  String get title => raw['title'] as String? ?? '';
  String get detail => raw['detail'] as String? ?? '';
  bool get inCall => raw['inCall'] == true;
  Map<String, dynamic> get helper => (raw['helper'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get session => (helper['session'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get link => (raw['link'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get pairing => (link['pairing'] as Map?)?.cast<String, dynamic>() ?? const {};
  bool get paired => link['paired'] == true;

  /// The first setup has never been finished on this phone: a new user, not a failure.
  bool get settingUp => code == 'not_paired' && link['everPaired'] != true;

  /// A call has been recorded since the setup, or the user skipped the test call.
  bool get tested => link['callOk'] == true || prefs['testSkipped'] == true;
  bool get helperUp => helper.isNotEmpty;
  Map<String, dynamic> get perms => (raw['perms'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get prefs => (raw['prefs'] as Map?)?.cast<String, dynamic>() ?? const {};
  String get dir => raw['dir'] as String? ?? '';

  /// The language chosen in Settings, empty when the app follows the phone.
  String get lang => raw['lang'] as String? ?? '';

  /// The language to show: the choice, or else the phone's first language that the app has.
  String get langNow => raw['langNow'] as String? ?? '';

  /// The maker of the phone, in lower case: the tips against closing the app differ by maker.
  String get maker => raw['maker'] as String? ?? '';
  String get version => raw['version'] as String? ?? '';

  bool get enabled => prefs['enabled'] != false;
  bool get recording => helper['recording'] == true;
  bool get recordingHealthy => recording && session['hadAudio'] == true && ((session['silentMs'] as num?) ?? 0) < 5000;
  Duration get recorded => Duration(milliseconds: (session['recordedMs'] as num?)?.toInt() ?? 0);
  int get lastResultAt => ((helper['lastResult'] as Map?)?['endedAt'] as num?)?.toInt() ?? 0;

  /// The first seconds of a call, before audio has arrived: not a failure yet.
  bool get recordingStarting => inCall && armed && recorded.inSeconds < 4 && session['hadAudio'] != true;

  /// The one-glance state behind the icon in the top bar.
  StatusKind get status {
    if (!enabled) return StatusKind.off;
    if (inCall) return recordingHealthy || recordingStarting ? StatusKind.recording : StatusKind.problem;
    if (armed) return StatusKind.ready;
    if (code == 'starting' || code == 'checking') return StatusKind.starting;
    return StatusKind.problem;
  }

  /// The large panel on the main screen is for a call in progress and for every state in which
  /// calls are not recorded. When all is well the icon in the bar is enough.
  bool get needsPanel => status == StatusKind.problem || status == StatusKind.recording || status == StatusKind.off;

  /// Optional permissions that are still missing (recording works without them).
  List<String> get missingExtras => ['notifications', 'callLog', 'overlay', 'allFiles', 'battery'].where((k) => perms[k] != true).toList();
}

class Api {
  static const _ch = MethodChannel('callrec');

  static Future<Health> state() async => Health((jsonDecode(await _ch.invokeMethod<String>('state') ?? '{}') as Map).cast<String, dynamic>());

  /// The list of recordings as the Android side sends it, to see whether it has changed.
  static Future<String> recordingsRaw() async => await _ch.invokeMethod<String>('recordings') ?? '[]';

  static List<Recording> parseRecordings(String raw) => (jsonDecode(raw) as List).map((e) => Recording((e as Map).cast<String, dynamic>())).toList();

  static Future<List<Recording>> recordings() async => parseRecordings(await recordingsRaw());

  static Future<bool> delete(Recording r) async => await _ch.invokeMethod<bool>('delete', {'path': r.path, 'key': r.key}) ?? false;

  static Future<void> star(Recording r, bool star) => _ch.invokeMethod('star', {'key': r.key, 'star': star});

  static Future<void> setPref(String key, Object value) => _ch.invokeMethod('setPref', {'key': key, 'value': value});

  static Future<void> fix(String what) => _ch.invokeMethod('fix', {'what': what});

  static Future<void> pairStart() => _ch.invokeMethod('pairStart');

  static Future<void> pairStop() => _ch.invokeMethod('pairStop');

  static Future<void> pairSubmit(String code, int port) => _ch.invokeMethod('pairSubmit', {'code': code, 'port': port});

  static Future<void> linkStart() => _ch.invokeMethod('linkStart');

  /// Tells the Android side that the call a notification asked for is on the screen.
  static Future<void> opened() => _ch.invokeMethod('opened');

  static Future<String> lang() async => await _ch.invokeMethod<String>('lang') ?? '';

  static Future<Map<String, dynamic>> selfCheck() async => (jsonDecode(await _ch.invokeMethod<String>('selfCheck') ?? '{}') as Map).cast<String, dynamic>();
}

/// Polls the native side while the app is on screen.
class AppModel extends ChangeNotifier with WidgetsBindingObserver {
  AppModel() {
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Health? health;

  /// The language to show, as the Android side worked it out. It follows the phone when the
  /// phone's language changes.
  final lang = ValueNotifier<String>('');
  List<Recording> recordings = const [];
  bool loaded = false;
  Timer? _timer;
  int _ticks = 0;
  int _lastResultAt = -1;
  bool _busy = false;

  /// What was shown last. The screens are told to redraw only when one of these changes:
  /// asking every second is cheap, drawing every page every second is not.
  String _stateSeen = '', _listSeen = '';
  int _daySeen = -1;

  /// The state without the one field that differs on every answer, the helper's clock.
  static String _signature(Map<String, dynamic> raw) {
    final helper = raw['helper'];
    if (helper is! Map || !helper.containsKey('now')) return jsonEncode(raw);
    return jsonEncode({
      ...raw,
      'helper': {...helper}..remove('now'),
    });
  }

  void _start() {
    _timer?.cancel();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      final h = await Api.state();
      final sig = _signature(h.raw);
      var changed = sig != _stateSeen;
      _stateSeen = sig;
      health = h;
      if (h.langNow.isNotEmpty) lang.value = h.langNow;
      final newResult = h.lastResultAt != _lastResultAt;
      _lastResultAt = h.lastResultAt;
      if (!loaded || newResult || _ticks % 10 == 0) changed = await reload(notify: false) || changed;
      _ticks++;
      // "Today" and "Yesterday" in the list move on at midnight.
      final day = DateTime.now().day;
      if (day != _daySeen) changed = true;
      _daySeen = day;
      if (changed) notifyListeners();
    } catch (_) {
    } finally {
      _busy = false;
    }
  }

  /// Reads the list again. The answer says whether it differs from the one shown.
  Future<bool> reload({bool notify = true}) async {
    var changed = false;
    try {
      final raw = await Api.recordingsRaw();
      changed = !loaded || raw != _listSeen;
      if (changed) recordings = Api.parseRecordings(raw);
      _listSeen = raw;
      loaded = true;
    } catch (_) {}
    if (notify) notifyListeners();
    return changed;
  }

  Future<void> refresh() async {
    await _tick();
    await reload();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }
}

String clock(Duration d) {
  final s = d.inSeconds;
  final mm = (s ~/ 60 % 60).toString();
  final ss = (s % 60).toString().padLeft(2, '0');
  return s >= 3600 ? '${s ~/ 3600}:${mm.padLeft(2, '0')}:$ss' : '$mm:$ss';
}

String dayLabel(DateTime d, L l) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return l.today;
  if (diff == 1) return l.yesterday;
  // Plain "sr" would give the dates in Cyrillic.
  final locale = l.localeName == 'sr' ? 'sr_Latn' : l.localeName;
  if (diff > 0 && diff < 7) {
    final name = DateFormat.EEEE(locale).format(d);
    return name[0].toUpperCase() + name.substring(1);
  }
  return (d.year == now.year ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale)).format(d);
}

String timeLabel(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
