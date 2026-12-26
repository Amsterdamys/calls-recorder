import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// What the language model wrote about one call. Without a [topic] there was nothing to note;
/// [failed] when it could not be done.
class Notes {
  const Notes({this.topic = '', this.summary = '', this.facts = const [], this.todo = const [], this.open = const [], this.failed = false});
  final String topic, summary;
  final List<String> facts, todo, open;
  final bool failed;

  static final _empty = RegExp(r'^(none|nothing|n/?a|no|нет|ничего|nema|ništa|nijedan|-|—)?[.!]?$', caseSensitive: false, unicode: true);

  static Notes? parse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final j = (jsonDecode(raw) as Map).cast<String, dynamic>();
    // The model sometimes fills an empty part with a word that says it is empty.
    List<String> list(String k) => [
      for (final e in (j[k] as List? ?? const []))
        if (!_empty.hasMatch('$e'.trim())) '$e',
    ];
    return Notes(
      topic: j['topic'] as String? ?? '',
      summary: j['summary'] as String? ?? '',
      facts: list('facts'),
      todo: list('todo'),
      open: list('open'),
      failed: j['failed'] == true,
    );
  }
}

/// One stretch of speech in a transcript: when it starts, how long it is, what was said.
class TextLine {
  const TextLine(this.at, this.length, this.text, {this.who = 0});
  final Duration at, length;
  final String text;

  /// Who said it: 1 the owner of the phone, 2 the other person, 0 when the recording does not tell.
  final int who;
}

/// What was said in one call. [failed] when the call could not be transcribed.
class Transcript {
  const Transcript(this.lines, {this.failed = false});
  final List<TextLine> lines;
  final bool failed;

  static Transcript? parse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final j = (jsonDecode(raw) as Map).cast<String, dynamic>();
    return Transcript([
      for (final l in (j['lines'] as List? ?? const []))
        TextLine(
          Duration(milliseconds: (l['t'] as num).toInt()),
          Duration(milliseconds: (l['d'] as num?)?.toInt() ?? 0),
          l['text'] as String? ?? '',
          who: (l['who'] as num?)?.toInt() ?? 0,
        ),
    ], failed: j['failed'] == true);
  }

  /// The whole text for copying, with [you] and [other] before what each of them said.
  String text(String you, String other) =>
      [for (final (i, l) in lines.indexed) l.who == 0 || (i > 0 && lines[i - 1].who == l.who) ? l.text : '${l.who == 1 ? you : other}: ${l.text}'].join('\n');
}

/// What the list shows. A recording whose direction is not known is only under [Direction.all].
/// [said] are the calls in which the words of [query] were said, found in the transcripts.
List<Recording> filterRecordings(
  List<Recording> all, {
  Direction direction = Direction.all,
  bool starredOnly = false,
  String query = '',
  Set<String> said = const {},
}) {
  final q = query.trim().toLowerCase();
  final digits = q.replaceAll(' ', '');
  return all.where((r) {
    if (direction == Direction.incoming && !r.incoming) return false;
    if (direction == Direction.outgoing && !r.outgoing) return false;
    if (starredOnly && !r.star) return false;
    if (q.isEmpty) return true;
    return r.name.toLowerCase().contains(q) || (digits.isNotEmpty && r.number.replaceAll(' ', '').contains(digits)) || said.contains(r.key);
  }).toList();
}

enum StatusKind { ready, recording, starting, off, problem }

/// The steps of the one-time setup, in the order they have to be done.
/// Recording works from [keep] on: the two steps after the test call make it last and add transcripts.
enum SetupStep { developer, wifi, debugging, pair, start, test, keep, text, notes, done }

/// The steps that need the user, in order; these are the ones the setup page counts. The recorder
/// starts by itself, and the two models are an offer.
const ownSteps = [SetupStep.developer, SetupStep.wifi, SetupStep.debugging, SetupStep.pair, SetupStep.test, SetupStep.keep];

/// The step the user has to do now. Earlier steps are done, later ones have to wait.
/// [debuggingConfirmed] is the user's word that Wireless debugging is on, for a phone that
/// does not let the app read that switch.
/// [tested] is true once a call has been recorded, or the user chose to skip the test call.
SetupStep setupStep(Health h, {bool debuggingConfirmed = false, bool tested = true}) {
  if (h.helperUp) {
    if (!tested) return SetupStep.test;
    if (!h.keepSettled) return SetupStep.keep;
    if (!h.textSettled) return SetupStep.text;
    if (!h.notesSettled) return SetupStep.notes;
    return SetupStep.done;
  }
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

  /// The step "stop the phone from closing the app": the user said it is done, or left it for later.
  bool get keepSettled => prefs['keepDone'] == true || prefs['keepSkipped'] == true;

  /// The step that offers transcripts: the speech model is on the phone, the user said
  /// "not now", or this phone cannot run it.
  bool get textSettled => speechReady || prefs['textSkipped'] == true || text['unsupported'] == true;

  /// The step that offers notes. They are written from transcripts, so without the speech
  /// model there is nothing to offer yet.
  bool get notesSettled => !speechReady || notesReady || prefs['notesSkipped'] == true || notes['unsupported'] == true || text['unsupported'] == true;

  /// How many of those three steps are still open, once recording works.
  int setupLeft({required bool tested}) => helperUp && tested ? (keepSettled ? 0 : 1) + (textSettled ? 0 : 1) + (notesSettled ? 0 : 1) : 0;
  Map<String, dynamic> get perms => (raw['perms'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get prefs => (raw['prefs'] as Map?)?.cast<String, dynamic>() ?? const {};

  /// Transcripts: whether they are on, the state of the speech model, and the call being written now.
  Map<String, dynamic> get text => (raw['text'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get speech => (text['model'] as Map?)?.cast<String, dynamic>() ?? const {};
  bool get textOn => text['enabled'] == true;
  bool get speechReady => speech['state'] == 'ready';

  /// The key of the call that is being transcribed, empty when none is.
  String get textCurrent => text['current'] as String? ?? '';

  /// The calls that wait for their transcript.
  List<String> get textQueue => (text['queue'] as List?)?.cast<String>() ?? const [];
  int get textPercent => (((text['progress'] as num?) ?? 0) * 100).round();

  /// How far the whole queue of calls is, not only the one being written now.
  double get textOverall => ((text['overall'] as num?) ?? 0).toDouble();

  /// Notes: whether they are on, the state of the language model, and the call being read now.
  Map<String, dynamic> get notes => (raw['notes'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get notesModel => (notes['model'] as Map?)?.cast<String, dynamic>() ?? const {};
  bool get notesOn => notes['enabled'] == true;
  bool get notesReady => notesModel['state'] == 'ready';
  String get notesCurrent => notes['current'] as String? ?? '';
  /// The calls whose notes follow at once, the one being read now included.
  List<String> get notesQueue => (notes['queue'] as List?)?.cast<String>() ?? const [];
  double get notesOverall => ((notes['overall'] as num?) ?? 0).toDouble();
  String get notesName => notesModel['name'] as String? ?? '';

  /// New calls whose text is ready and has not been looked at yet.
  List<String> get fresh => (raw['ready'] as List?)?.cast<String>() ?? const [];

  /// Maker, name and version of the speech model.
  String get speechName => speech['name'] as String? ?? '';

  /// The backup or restore that is running, and how the last one ended.
  Map<String, dynamic> get backup => (raw['backup'] as Map?)?.cast<String, dynamic>() ?? const {};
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
  /// With [open]: the page of that call is wanted, not the player.
  bool get openPage => raw['openPage'] == true;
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

  /// The text of this call has been looked at: it is no longer marked as new.
  static Future<void> seen(String key) => _ch.invokeMethod('seen', {'key': key});

  /// Opens the phone's dialog to choose where the backup is saved; the backup starts when a place is chosen.
  static Future<void> backupPick(String name) => _ch.invokeMethod('backupPick', {'name': name});

  /// Opens the phone's dialog to choose a backup file; reading it starts when a file is chosen.
  static Future<void> restorePick() => _ch.invokeMethod('restorePick');

  /// The calls that have a transcript, by key: 'ok', 'empty' or 'failed'.
  static Future<String> textsRaw() async => await _ch.invokeMethod<String>('texts') ?? '{}';
  static Future<Transcript?> transcript(String key) async => Transcript.parse(await _ch.invokeMethod<String>('transcript', {'key': key}));

  /// Asks for the transcript of one call, or with an empty key of every call that has none.
  static Future<void> transcribe(String key) => _ch.invokeMethod('transcribe', {'key': key});

  /// The calls in which the words were said: for each key, the lines that hold them.
  static Future<Map<String, List<TextLine>>> searchText(String query) async {
    final raw = await _ch.invokeMethod<String>('searchText', {'query': query}) ?? '{}';
    return (jsonDecode(raw) as Map).map(
      (k, v) =>
          MapEntry(k as String, [for (final h in v as List) TextLine(Duration(milliseconds: (h['t'] as num).toInt()), Duration.zero, h['text'] as String)]),
    );
  }

  /// The calls that have notes, by key, each with its topic.
  static Future<String> topicsRaw() async => await _ch.invokeMethod<String>('topics') ?? '{}';
  static Future<Notes?> notes(String key) async => Notes.parse(await _ch.invokeMethod<String>('notes', {'key': key}));

  /// Asks for the notes of one call, or with an empty key of every transcript that has none.
  static Future<void> notesDo(String key) => _ch.invokeMethod('notesDo', {'key': key});
  static Future<void> notesStart() => _ch.invokeMethod('notesStart');
  static Future<void> notesCancel() => _ch.invokeMethod('notesCancel');
  static Future<void> notesDelete() => _ch.invokeMethod('notesDelete');

  /// Opens the phone's own dialler with the number typed in. False when the phone has none.
  static Future<bool> dial(String number) async => await _ch.invokeMethod<bool>('dial', {'number': number}) ?? false;

  /// Hands the downloaded new version of the app to Android. False when Android could not take it.
  static Future<bool> installUpdate(String path) async => await _ch.invokeMethod<bool>('installUpdate', {'path': path}) ?? false;

  /// Android says that it did not replace the app: the user said no there (true), or it could not (false).
  static void onUpdateEnded(void Function(bool aborted) ended) => _ch.setMethodCallHandler((call) async {
    if (call.method == 'updateEnded') ended(call.arguments == true);
  });

  static Future<void> speechStart() => _ch.invokeMethod('speechStart');
  static Future<void> speechCancel() => _ch.invokeMethod('speechCancel');
  static Future<void> speechDelete() => _ch.invokeMethod('speechDelete');

  /// The app has told the user how the last backup or restore ended.
  static Future<void> backupSeen() => _ch.invokeMethod('backupSeen');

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

  /// The calls that have a transcript, by key: 'ok', 'empty' when no speech was found, or 'failed'.
  Map<String, String> texts = const {};

  /// The calls that have notes, by key, each with its topic; empty when there was nothing to note.
  Map<String, String> topics = const {};
  bool loaded = false;
  Timer? _timer;
  int _ticks = 0;
  int _lastResultAt = -1;
  bool _busy = false;

  /// What was shown last. The screens are told to redraw only when one of these changes:
  /// asking every second is cheap, drawing every page every second is not.
  String _stateSeen = '', _listSeen = '', _textsSeen = '', _topicsSeen = '', _textCurrent = '', _notesCurrent = '';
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
    // Back on the screen: calls and transcripts may have come in the meantime, so the list is read at once.
    _ticks = 0;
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
      // A transcript or the notes of a call have just been finished, or the next ones begun.
      final textMoved = h.textCurrent != _textCurrent || h.notesCurrent != _notesCurrent;
      _textCurrent = h.textCurrent;
      _notesCurrent = h.notesCurrent;
      if (!loaded || newResult || textMoved || _ticks % 10 == 0) changed = await reload(notify: false) || changed;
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
      final rawTexts = await Api.textsRaw();
      final rawTopics = await Api.topicsRaw();
      changed = !loaded || raw != _listSeen || rawTexts != _textsSeen || rawTopics != _topicsSeen;
      if (raw != _listSeen || !loaded) recordings = Api.parseRecordings(raw);
      if (rawTexts != _textsSeen) texts = (jsonDecode(rawTexts) as Map).map((k, v) => MapEntry(k as String, '$v'));
      if (rawTopics != _topicsSeen) topics = (jsonDecode(rawTopics) as Map).map((k, v) => MapEntry(k as String, '$v'));
      _topicsSeen = rawTopics;
      _listSeen = raw;
      _textsSeen = rawTexts;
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

/// The time the way the phone shows it: "14:05" or "2:05 PM".
String timeLabel(BuildContext context, DateTime d) => MaterialLocalizations.of(
  context,
).formatTimeOfDay(TimeOfDay.fromDateTime(d), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
