import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:callrec/update_info.dart';
import 'package:callrec/update_place.dart';
import 'package:callrec/update_private.dart';
import 'package:callrec/update_source.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// A place on this computer that answers as the storage and as GitHub do.
class _Site {
  _Site(this.server) : at = 'http://127.0.0.1:${server.port}/' {
    server.listen(_answer);
  }

  final HttpServer server;

  /// Its address; still its address when it is gone.
  final String at;

  /// What each path answers: bytes, a status, or a function that answers
  /// by itself. A path that is not here answers as the storage does for a
  /// file that is not there: 403, because nobody may list.
  final pages = <String, Object>{};

  /// The paths that were asked for, in order.
  final asked = <String>[];

  Future<void> _answer(HttpRequest request) async {
    asked.add(request.uri.path);
    final page = pages[request.uri.path];
    final response = request.response;
    try {
      if (page is Future<void> Function(HttpRequest)) {
        await page(request);
        return;
      }
      if (page is List<int>) {
        response.contentLength = page.length;
        response.add(page);
      } else {
        response.statusCode = page is int ? page : HttpStatus.forbidden;
      }
      await response.close();
    } catch (_) {
      // The other side hung up: that is what some tests are about.
    }
  }
}

void main() {
  const code = 'K7QDM2XP9RTAHV4C';
  const app = 'call-recorder';
  final at = UpdatePlace(app, code);
  late Directory tmp;
  late _Site site;
  late List<int> seed;
  late String key;

  final content = utf8.encode('the new app, ' * 5000);
  final apk = UpdateFile(name: 'CallRecorder.apk', bytes: content.length, sha256: '${sha256.convert(content)}');
  UpdateInfo version(String name, int build) => UpdateInfo(version: name, build: build, files: {'android': apk});

  PrivateSource private({Duration? timeout, String? place}) => PrivateSource(
    place: place ?? site.at,
    app: app,
    key: key,
    timeout: timeout ?? const Duration(seconds: 5),
    idle: const Duration(seconds: 5),
  );

  /// [clear] as the storage holds a file: locked with [key].
  Future<List<int>> locked(List<int> clear, List<int> key) async =>
      [for (final chunk in await lockFile(Stream.value(clear), key).toList()) ...chunk];

  /// A page that sends [bytes] without saying first how many there are,
  /// so that what is wrong with them shows only as they are read.
  Future<void> Function(HttpRequest) unsized(List<int> bytes) => (request) async {
    request.response.add(bytes);
    await request.response.close();
  };

  /// Puts [info] into the storage, sealed for [forCode], and its locked file beside it.
  Future<void> store(UpdateInfo info, {String forCode = code, List<int>? signedWith, bool file = true}) async {
    final where = UpdatePlace(app, forCode);
    final bytes = info.encode();
    site.pages[where.infoAddress('/').path] = await sealInfo(bytes, await sign(bytes, signedWith ?? seed), where.key);
    if (file) site.pages[where.fileAddress('/', info.version).path] = await locked(content, where.fileKey(info.version));
  }

  /// Publishes [info] the open way, as the releases of GitHub have it.
  Future<void> release(UpdateInfo info, {bool file = true}) async {
    final bytes = info.encode();
    site.pages['/releases/latest/download/update.json'] = bytes;
    site.pages['/releases/latest/download/update.json.sig'] = utf8.encode('${await sign(bytes, seed)}\n');
    if (file) site.pages['/releases/download/v${info.version}/${apk.name}'] = content;
  }

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('update_private_test');
    site = _Site(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    seed = List.generate(32, (i) => i + 1);
    key = await publicKeyOf(seed);
  });

  tearDown(() async {
    await site.server.close(force: true);
    tmp.deleteSync(recursive: true);
  });

  group('what the storage says to somebody with the code', () {
    test('is the version in the sealed file, asked for at the calculated address and nowhere else', () async {
      await store(version('1.8.0', 21));
      final look = await private().look(code);
      expect(look.answer, PlaceAnswer.found);
      expect(look.info!.version, '1.8.0');
      expect(look.info!.build, 21);
      expect(site.asked, ['/fd6a2265608da99065b0af3356b0dbe5/021fd855b7408953ac6f3e937edc6349']);
    });

    test('is "no such file" for another code: the storage answers 403, since nobody may list', () async {
      await store(version('1.8.0', 21));
      final look = await private().look('K7QDM2XP9RTAHV4D');
      expect(look.answer, PlaceAnswer.noFile);
      expect(look.info, isNull);
    });

    test('is "no such file" for 404 too', () async {
      site.pages[at.infoAddress('/').path] = HttpStatus.notFound;
      expect((await private().look(code)).answer, PlaceAnswer.noFile);
    });

    test('is "no such file" when what is there does not open with the code', () async {
      await store(version('1.8.0', 21), forCode: 'K7QDM2XP9RTAHV4D');
      site.pages[at.infoAddress('/').path] = site.pages[UpdatePlace(app, 'K7QDM2XP9RTAHV4D').infoAddress('/').path]!;
      expect((await private().look(code)).answer, PlaceAnswer.noFile);
    });

    test('is not believed when the file is sealed with the code but signed with another key', () async {
      await store(version('9.9.9', 999), signedWith: List.filled(32, 9));
      final look = await private().look(code);
      expect(look.answer, PlaceAnswer.noFile);
      expect(look.info, isNull);
    });

    test('is not believed when the sealed, signed file is no version', () async {
      final bytes = utf8.encode('{"version": "../../etc", "build": 21, "files": {}}');
      site.pages[at.infoAddress('/').path] = await sealInfo(bytes, await sign(bytes, seed), at.key);
      expect((await private().look(code)).answer, PlaceAnswer.noFile);
    });

    test('is not read when it is far too long to be such a file', () async {
      site.pages[at.infoAddress('/').path] = List.filled(kUpdateInfoMaxBytes + 1000, 1);
      expect((await private().look(code)).answer, PlaceAnswer.noFile);
    });

    test('is "no answer" when the storage is in trouble itself', () async {
      for (final status in [HttpStatus.internalServerError, HttpStatus.serviceUnavailable, HttpStatus.tooManyRequests]) {
        site.pages[at.infoAddress('/').path] = status;
        expect((await private().look(code)).answer, PlaceAnswer.noAnswer, reason: '$status');
      }
    });

    test('is "no answer" when nobody is there: no internet', () async {
      await site.server.close(force: true);
      expect((await private().look(code)).answer, PlaceAnswer.noAnswer);
    });

    test('is "no answer" from a place that never answers', () async {
      final waiting = Completer<void>();
      site.pages[at.infoAddress('/').path] = (HttpRequest r) => waiting.future;
      expect((await private(timeout: const Duration(milliseconds: 300)).look(code)).answer, PlaceAnswer.noAnswer);
      waiting.complete();
    });
  });

  group('the file of a version in the storage', () {
    test('is fetched from the address calculated for that version and unlocked with the code, whole', () async {
      final info = version('1.8.0', 21);
      await store(info);
      final steps = <int>[];
      final got = (await private().download(code, info, apk, tmp, progress: steps.add))!;
      expect(got.path, endsWith('/CallRecorder.apk'));
      expect(got.readAsBytesSync(), content);
      expect(site.asked.last, '/fd6a2265608da99065b0af3356b0dbe5/48d8e7b84310cee35fb8c8f756efdf3f');
      expect(steps.last, content.length, reason: 'the progress counts the bytes of the file itself');
      expect(tmp.listSync(), hasLength(1));
    });

    test('is in the storage as bytes that say nothing, under a name that says nothing', () async {
      final info = version('1.8.0', 21);
      await store(info);
      final path = at.fileAddress('/', '1.8.0').path;
      final held = site.pages[path]! as List<int>;
      expect(latin1.decode(held).contains('the new app'), isFalse);
      expect(held.length, lockedLength(content.length));
      expect(path.contains('apk') || path.contains('Recorder') || path.contains('1.8.0'), isFalse);
    });

    test('with a byte changed on the way is not kept', () async {
      final info = version('1.8.0', 21);
      await store(info);
      final path = at.fileAddress('/', '1.8.0').path;
      for (final byte in [7, 5000, 60000]) {
        site.pages[path] = [...await locked(content, at.fileKey('1.8.0'))]..[byte] ^= 1;
        expect(await private().download(code, info, apk, tmp), isNull, reason: 'byte $byte');
        expect(tmp.listSync(), isEmpty);
      }
    });

    test('that unlocks to other content than was signed is not kept', () async {
      final info = version('1.8.0', 21);
      await store(info);
      final other = [...content]..[7] ^= 1;
      site.pages[at.fileAddress('/', '1.8.0').path] = await locked(other, at.fileKey('1.8.0'));
      expect(await private().download(code, info, apk, tmp), isNull);
      expect(tmp.listSync(), isEmpty);
    });

    test('that lies there unlocked, or locked for another version, is not kept', () async {
      final info = version('1.8.0', 21);
      await store(info);
      final path = at.fileAddress('/', '1.8.0').path;
      for (final page in [content, unsized(content), await locked(content, at.fileKey('1.8.1'))]) {
        site.pages[path] = page;
        expect(await private().download(code, info, apk, tmp), isNull);
        expect(tmp.listSync(), isEmpty);
      }
    });

    test('that was cut short is not kept', () async {
      final info = version('1.8.0', 21);
      await store(info);
      final path = at.fileAddress('/', '1.8.0').path;
      final whole = await locked(content, at.fileKey('1.8.0'));
      // With the length said first, and without: then only the unlocking can tell.
      for (final length in [whole.length - 1, whole.length - 16, 40000, 16]) {
        for (final page in [whole.sublist(0, length), unsized(whole.sublist(0, length))]) {
          site.pages[path] = page;
          expect(await private().download(code, info, apk, tmp), isNull, reason: '$length bytes');
          expect(tmp.listSync(), isEmpty);
        }
      }
      site.pages[path] = unsized(whole);
      expect((await private().download(code, info, apk, tmp))!.readAsBytesSync(), content, reason: 'whole, it is kept');
    });

    test('is nothing for somebody with another code', () async {
      final info = version('1.8.0', 21);
      await store(info);
      expect(await private().download('K7QDM2XP9RTAHV4D', info, apk, tmp), isNull);
    });
  });

  group('the two sources together', () {
    String? saved;
    UpdateSources both({bool open = true, bool closed = true}) => UpdateSources(
      public: open
          ? UpdateSource(from: '${site.at}releases/', key: key, timeout: const Duration(seconds: 5), idle: const Duration(seconds: 5))
          : null,
      private: closed ? private() : null,
      code: () => saved,
    );

    setUp(() => saved = code);

    test('without a code only the open one is asked', () async {
      saved = null;
      await release(version('1.8.0', 21));
      await store(version('1.8.1', 22));
      final sources = both();
      expect((await sources.latest())?.version, '1.8.0');
      expect(site.asked.every((path) => path.startsWith('/releases/')), isTrue);
      expect(sources.lastAnswer, isNull);
    });

    test('with a code the newer of the two answers is taken', () async {
      await release(version('1.8.0', 21));
      await store(version('1.8.1', 22));
      final sources = both();
      expect((await sources.latest())?.version, '1.8.1');
      expect(sources.lastAnswer, PlaceAnswer.found);

      await release(version('1.8.2', 23));
      expect((await sources.latest())?.version, '1.8.2');
    });

    test('when both name the same version its file comes from the storage, and the open source is not asked for it', () async {
      final info = version('1.8.0', 21);
      await release(info);
      await store(info);
      final sources = both();
      final found = (await sources.latest())!;
      site.asked.clear();
      final got = (await sources.download(found, apk, tmp))!;
      expect(got.readAsBytesSync(), content);
      expect(site.asked, [at.fileAddress('/', '1.8.0').path]);
    });

    test('a version only the open source names is fetched from there', () async {
      await release(version('1.8.2', 23));
      await store(version('1.8.1', 22));
      final sources = both();
      final found = (await sources.latest())!;
      site.asked.clear();
      expect(await sources.download(found, apk, tmp), isNotNull);
      expect(site.asked, ['/releases/download/v1.8.2/CallRecorder.apk']);
    });

    test('the storage cannot be reached: the open source still tells of its version', () async {
      await release(version('1.8.0', 21));
      site.pages[at.infoAddress('/').path] = HttpStatus.serviceUnavailable;
      final sources = both();
      expect((await sources.latest())?.version, '1.8.0');
      expect(sources.lastAnswer, PlaceAnswer.noAnswer);
    });

    test('the code no longer works: the open source still tells of its version, and the app knows about the code', () async {
      await release(version('1.8.0', 21));
      final sources = both();
      expect((await sources.latest())?.version, '1.8.0');
      expect(sources.lastAnswer, PlaceAnswer.noFile);
    });

    test('the open source is gone: the storage alone tells of its version', () async {
      await store(version('1.8.1', 22));
      expect((await both().latest())?.version, '1.8.1');
      expect((await both(open: false).latest())?.version, '1.8.1');
    });

    test('neither answers: nothing is known', () async {
      await site.server.close(force: true);
      final sources = both();
      expect(await sources.latest(), isNull);
      expect(sources.lastAnswer, PlaceAnswer.noAnswer);
    });

    test('the file is missing in the storage but both named the version: it is fetched the open way', () async {
      final info = version('1.8.0', 21);
      await release(info);
      await store(info, file: false);
      final sources = both();
      final found = (await sources.latest())!;
      expect((await sources.download(found, apk, tmp))!.readAsBytesSync(), content);
    });

    test('a download that the user stopped is not tried a second way', () async {
      final info = version('1.8.0', 21);
      await release(info);
      await store(info, file: false);
      final sources = both();
      final found = (await sources.latest())!;
      site.asked.clear();
      expect(await sources.download(found, apk, tmp, stopped: () => true), isNull);
      expect(site.asked, [at.fileAddress('/', '1.8.0').path]);
    });

    test('an app without a place has no storage to ask, whatever is saved', () async {
      await release(version('1.8.0', 21));
      await store(version('1.8.1', 22));
      final sources = both(closed: false);
      expect(sources.hasPlace, isFalse);
      expect((await sources.latest())?.version, '1.8.0');
    });

    test('trying a code asks the storage and says what it answered', () async {
      await store(version('1.8.0', 21));
      final sources = both();
      expect((await sources.tryCode(code)).answer, PlaceAnswer.found);
      expect((await sources.tryCode('K7QDM2XP9RTAHV4D')).answer, PlaceAnswer.noFile);
    });

    test('an answer about a code that was replaced meanwhile says nothing about the new one', () async {
      await store(version('1.8.0', 21));
      final sources = both();
      saved = 'K7QDM2XP9RTAHV4D';
      await sources.latest();
      expect(sources.lastAnswer, PlaceAnswer.noFile);
      saved = code;
      expect(sources.lastAnswer, isNull, reason: 'that was about the other code');
      sources.note(code, PlaceAnswer.found);
      expect(sources.lastAnswer, PlaceAnswer.found);
      // A check that was on its way with the old code ends now: it does not speak for the new one.
      sources.note('K7QDM2XP9RTAHV4D', PlaceAnswer.noFile);
      expect(sources.lastAnswer, isNull);
    });

    test('says so whenever the storage has answered about the saved code', () async {
      await store(version('1.8.0', 21));
      final heard = <PlaceAnswer?>[];
      final sources = both()..heard = heard.add;
      await sources.latest();
      saved = 'K7QDM2XP9RTAHV4D';
      await sources.latest();
      saved = null;
      await sources.latest();
      expect(heard, [PlaceAnswer.found, PlaceAnswer.noFile, null]);
    });
  });
}
