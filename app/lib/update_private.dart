import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'update_info.dart';
import 'update_place.dart';
import 'update_source.dart';

/// What the storage said when it was asked about a code.
enum PlaceAnswer {
  /// The sealed file is there, opens with the code and is the owner's.
  found,

  /// The storage answered, and there is no such file for this code, or
  /// what is there is not the owner's: the code does not fit, or no
  /// longer does.
  noFile,

  /// No answer: no internet, or the storage is in trouble itself.
  noAnswer,
}

/// Takes the sum of a file when it is whole.
class _Sum implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

/// One answer of the storage: what it said, and the newest version when
/// it named one.
class PlaceLook {
  const PlaceLook(this.answer, [this.info]);
  final PlaceAnswer answer;
  final UpdateInfo? info;
}

/// The storage where the versions are published for those with the
/// update code (`update_place.dart`): says which is the newest and
/// fetches its file.
///
/// Nothing is asked without a code, and nothing about the app or the
/// phone is sent: one address is fetched, and later one file.
class PrivateSource {
  PrivateSource({
    this.place = kUpdatePlace,
    this.app = kUpdateApp,
    this.key = kUpdateKey,
    this.timeout = const Duration(seconds: 20),
    this.idle = const Duration(seconds: 30),
  });

  /// The storage's address, ending in a slash.
  final String place;

  /// This app's name in it.
  final String app;

  /// The public half of the key the published file must be signed with.
  final String key;

  /// How long connecting, and the small file, may take.
  final Duration timeout;

  /// How long a download may stand still before it is given up.
  final Duration idle;

  /// What the storage says to somebody with [code] (as `readCode` gives
  /// it). Never an error: whatever goes wrong is one of the answers.
  Future<PlaceLook> look(String code) async {
    final at = UpdatePlace(app, code);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      return await _look(client, at).timeout(timeout);
    } catch (_) {
      return const PlaceLook(PlaceAnswer.noAnswer);
    } finally {
      client.close(force: true);
    }
  }

  Future<PlaceLook> _look(HttpClient client, UpdatePlace at) async {
    const none = PlaceLook(PlaceAnswer.noFile);
    final response = await (await client.getUrl(at.infoAddress(place))).close();
    // A storage that nobody may list answers "forbidden" for a file that
    // is not there.
    if (response.statusCode == HttpStatus.forbidden ||
        response.statusCode == HttpStatus.notFound) {
      return none;
    }
    if (response.statusCode != HttpStatus.ok) {
      return const PlaceLook(PlaceAnswer.noAnswer);
    }
    final sealed = <int>[];
    await for (final chunk in response) {
      sealed.addAll(chunk);
      if (sealed.length > kUpdateInfoMaxBytes + 256) return none;
    }
    final opened = await openInfo(sealed, at.key);
    if (opened == null) return none;
    final (bytes, signature) = opened;
    // Everybody with the code could seal a file: only the signature says
    // that this one is the owner's.
    if (!await signedBy(bytes, signature, key)) return none;
    final info = UpdateInfo.parse(bytes);
    return info == null ? none : PlaceLook(PlaceAnswer.found, info);
  }

  /// Fetches [file] of the version [info] for somebody with [code] into
  /// [dir]; `null` when it did not come exactly as it was signed.
  ///
  /// In the storage the file is locked (`lockFile`) and has a name that
  /// says nothing: it is unlocked with the code as it comes, and kept
  /// only when what comes out has the size and the sum that were signed.
  /// [progress] counts the bytes of the file itself.
  Future<File?> download(
    String code,
    UpdateInfo info,
    UpdateFile file,
    Directory dir, {
    void Function(int received)? progress,
    bool Function()? stopped,
  }) async {
    final at = UpdatePlace(app, code);
    final part = File('${dir.path}/${file.name}.part');
    final client = HttpClient()..connectionTimeout = timeout;
    RandomAccessFile? out;
    try {
      await dir.create(recursive: true);
      final request = await client
          .getUrl(at.fileAddress(place, info.version))
          .timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) return null;
      final locked = lockedLength(file.bytes);
      final announced = response.contentLength;
      if (announced >= 0 && announced != locked) return null;
      out = await part.open(mode: FileMode.write);
      final sum = _Sum();
      final hasher = sha256.startChunkedConversion(sum);
      var came = 0;
      var received = 0;
      final coming = response.timeout(idle).map((chunk) {
        came += chunk.length;
        if (came > locked || (stopped?.call() ?? false)) {
          throw const FormatException('Dropped');
        }
        return chunk;
      });
      await for (final chunk in unlockFile(coming, at.fileKey(info.version))) {
        received += chunk.length;
        if (received > file.bytes) return null;
        hasher.add(chunk);
        await out.writeFrom(chunk);
        progress?.call(received);
      }
      hasher.close();
      await out.close();
      out = null;
      if (received != file.bytes || '${sum.value}' != file.sha256) return null;
      return await part.rename('${dir.path}/${file.name}');
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
      try {
        await out?.close();
      } catch (_) {
        // It is deleted next.
      }
      try {
        if (await part.exists()) await part.delete();
      } catch (_) {
        // Left for the next start to clear away.
      }
    }
  }
}

/// The places the app learns of new versions from: the open one (the
/// releases on GitHub), for as long as it is kept, and the storage for
/// those with the update code. The updater asks this as if it were one.
class UpdateSources {
  UpdateSources({this.public, this.private, required this.code});

  /// The open source; `null` once the app no longer has one.
  final UpdateSource? public;

  /// The storage; `null` when no place is built into the app.
  final PrivateSource? private;

  /// The saved code, as `readCode` gives it; `null` when there is none.
  final String? Function() code;

  /// Hears what the storage answered about the saved code, every time it
  /// was asked; `null` when there was no code to ask with.
  void Function(PlaceAnswer? answer)? heard;

  /// What the storage answered last, and the code it was asked with.
  (String, PlaceAnswer)? _answered;

  /// What the storage answered about the code that is saved now; `null`
  /// when it was not asked with that code. An answer about a code that
  /// was replaced meanwhile says nothing about the new one.
  PlaceAnswer? get lastAnswer {
    final answered = _answered;
    return answered != null && answered.$1 == code() ? answered.$2 : null;
  }

  /// The storage has answered [answer] about [code].
  void note(String code, PlaceAnswer answer) => _answered = (code, answer);

  /// The version the storage named last and the code it was named to,
  /// and whether the open source named the same one.
  (UpdateInfo, String)? _closed;
  bool _openToo = false;

  /// Whether this app has a storage to ask at all.
  bool get hasPlace => private != null;

  /// The newest version either place names: the one with the higher
  /// number, and the storage's when both name the same. `null` when
  /// neither can tell.
  Future<UpdateInfo?> latest() async {
    final code = private == null ? null : this.code();
    // Both at once: neither waits for the other.
    final asked = public?.latest();
    final look = code == null ? null : await private!.look(code);
    final open = await asked;
    if (code != null && look != null) {
      note(code, look.answer);
    } else {
      _answered = null;
    }
    heard?.call(look?.answer);
    final closed = look?.info;
    if (closed != null && code != null && (open == null || closed.build >= open.build)) {
      _closed = (closed, code);
      _openToo = open != null && open.build == closed.build;
      return closed;
    }
    _closed = null;
    return open;
  }

  /// Fetches [file] of [info] from the place that named it. A file that
  /// does not come from the storage is fetched the open way when that
  /// named the same version.
  Future<File?> download(
    UpdateInfo info,
    UpdateFile file,
    Directory dir, {
    void Function(int received)? progress,
    bool Function()? stopped,
  }) async {
    final closed = _closed;
    if (closed == null || !identical(closed.$1, info)) {
      return public?.download(info, file, dir, progress: progress, stopped: stopped);
    }
    final got = await private!.download(closed.$2, info, file, dir, progress: progress, stopped: stopped);
    if (got != null || !_openToo || (stopped?.call() ?? false)) return got;
    return public?.download(info, file, dir, progress: progress, stopped: stopped);
  }

  /// Asks the storage about a [code] somebody typed, before it is saved.
  Future<PlaceLook> tryCode(String code) async =>
      await private?.look(code) ?? const PlaceLook(PlaceAnswer.noAnswer);
}
