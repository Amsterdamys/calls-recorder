import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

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

  String get title => name.isNotEmpty ? name : (number.isNotEmpty ? number : 'Unknown number');
  bool get incoming => type == 1;
  bool get outgoing => type == 2;
}

class Health {
  Health(this.raw);
  final Map<String, dynamic> raw;

  bool get armed => raw['armed'] == true;
  String get code => raw['code'] as String? ?? '';
  String get title => raw['title'] as String? ?? '';
  String get detail => raw['detail'] as String? ?? '';
  bool get inCall => raw['inCall'] == true;
  Map<String, dynamic> get helper => (raw['helper'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get session => (helper['session'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get shizuku => (raw['shizuku'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get perms => (raw['perms'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get prefs => (raw['prefs'] as Map?)?.cast<String, dynamic>() ?? const {};
  String get dir => raw['dir'] as String? ?? '';

  bool get enabled => prefs['enabled'] != false;
  bool get recording => helper['recording'] == true;
  bool get recordingHealthy =>
      recording && session['hadAudio'] == true && ((session['silentMs'] as num?) ?? 0) < 5000;
  Duration get recorded => Duration(milliseconds: (session['recordedMs'] as num?)?.toInt() ?? 0);
  int get lastResultAt => ((helper['lastResult'] as Map?)?['endedAt'] as num?)?.toInt() ?? 0;

  /// Optional permissions that are still missing (recording works without them).
  List<String> get missingExtras =>
      ['notifications', 'callLog', 'overlay', 'allFiles', 'battery'].where((k) => perms[k] != true).toList();
}

class Api {
  static const _ch = MethodChannel('callrec');

  static Future<Health> state() async =>
      Health((jsonDecode(await _ch.invokeMethod<String>('state') ?? '{}') as Map).cast<String, dynamic>());

  static Future<List<Recording>> recordings() async {
    final list = jsonDecode(await _ch.invokeMethod<String>('recordings') ?? '[]') as List;
    return list.map((e) => Recording((e as Map).cast<String, dynamic>())).toList();
  }

  static Future<bool> delete(Recording r) async =>
      await _ch.invokeMethod<bool>('delete', {'path': r.path, 'key': r.key}) ?? false;

  static Future<void> star(Recording r, bool star) => _ch.invokeMethod('star', {'key': r.key, 'star': star});

  static Future<void> setPref(String key, Object value) => _ch.invokeMethod('setPref', {'key': key, 'value': value});

  static Future<void> fix(String what) => _ch.invokeMethod('fix', {'what': what});

  static Future<Map<String, dynamic>> selfCheck() async =>
      (jsonDecode(await _ch.invokeMethod<String>('selfCheck') ?? '{}') as Map).cast<String, dynamic>();
}

/// Polls the native side while the app is on screen.
class AppModel extends ChangeNotifier with WidgetsBindingObserver {
  AppModel() {
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Health? health;
  List<Recording> recordings = const [];
  bool loaded = false;
  Timer? _timer;
  int _ticks = 0;
  int _lastResultAt = -1;
  bool _busy = false;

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
      health = h;
      final changed = h.lastResultAt != _lastResultAt;
      _lastResultAt = h.lastResultAt;
      if (!loaded || changed || _ticks % 10 == 0) await reload(notify: false);
      _ticks++;
      notifyListeners();
    } catch (_) {
    } finally {
      _busy = false;
    }
  }

  Future<void> reload({bool notify = true}) async {
    try {
      recordings = await Api.recordings();
      loaded = true;
    } catch (_) {}
    if (notify) notifyListeners();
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

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return _days[d.weekday - 1];
  return '${d.day} ${_months[d.month - 1]}${d.year == now.year ? '' : ' ${d.year}'}';
}

String timeLabel(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
