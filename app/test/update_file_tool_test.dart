import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:callrec/update_info.dart';
import 'package:callrec/update_place.dart';

import '../tool/update_file.dart';

void main() {
  late Directory tmp;
  late Directory dist;
  late File keyFile;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('update_file_tool_test');
    dist = Directory('${tmp.path}/dist')..createSync();
    keyFile = File('${tmp.path}/keys/update-signing.key');
    File('${dist.path}/CallRecorder.apk').writeAsStringSync('android!');
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  group('the key', () {
    test('is made once, kept for the owner alone, and only its public half '
        'is given back', () async {
      final public = await makeKey(keyFile);
      expect(base64.decode(public), hasLength(32));
      final seed = base64.decode(keyFile.readAsStringSync().trim());
      expect(seed, hasLength(32));
      expect(await publicKeyOf(seed), public);
      expect(keyFile.statSync().modeString(), 'rw-------');
    });

    test('is never made a second time: the apps people have trust the '
        'first', () async {
      await makeKey(keyFile);
      final before = keyFile.readAsStringSync();
      await expectLater(makeKey(keyFile), throwsStateError);
      expect(keyFile.readAsStringSync(), before);
    });

    test('two keys are two keys', () async {
      final other = File('${tmp.path}/other.key');
      expect(await makeKey(keyFile), isNot(await makeKey(other)));
    });
  });

  group('the version', () {
    test('is read from the pubspec', () {
      final pubspec = File('${tmp.path}/pubspec.yaml')
        ..writeAsStringSync('name: x\nversion: 1.3.0+4\nenvironment:\n');
      expect(versionOf(pubspec), ('1.3.0', 4));
    });

    test('that is not there, or has no number, is an error', () {
      final pubspec = File('${tmp.path}/pubspec.yaml')
        ..writeAsStringSync('name: x\nversion: 1.3.0\n');
      expect(() => versionOf(pubspec), throwsFormatException);
      pubspec.writeAsStringSync('name: x\n');
      expect(() => versionOf(pubspec), throwsFormatException);
    });
  });

  group('what the command line asks for', () {
    test('words and options are told apart', () {
      final (words, options) = splitArgs([
        'sign',
        '/some/dist',
        '--key=/keys/try.key',
        '--version=1.3.0+4',
        '--trust=abc=',
      ]);
      expect(words, ['sign', '/some/dist']);
      expect(options, {
        'key': '/keys/try.key',
        'version': '1.3.0+4',
        'trust': 'abc=',
      });
      final (only, none) = splitArgs(['key']);
      expect(only, ['key']);
      expect(none, isEmpty);
    });

    test('an option the tool does not know, or one without a value, is an '
        'error', () {
      expect(() => splitArgs(['sign', '--force=1']), throwsFormatException);
      expect(() => splitArgs(['sign', '--key']), throwsFormatException);
      expect(() => splitArgs(['sign', '--key=']), throwsFormatException);
    });

    test('a version given by hand is read like the pubspec\'s', () {
      expect(versionFrom('1.3.0+4'), ('1.3.0', 4));
      for (final bad in ['1.3.0', '1.3+4', 'v1.3.0+4', '1.3.0+x', '']) {
        expect(() => versionFrom(bad), throwsFormatException, reason: bad);
      }
    });
  });

  group('the file of a release', () {
    test('names its file with its size and sum', () async {
      final info = await describe(dist, version: '1.3.0', build: 4);
      expect(info.version, '1.3.0');
      expect(info.build, 4);
      expect(info.files.keys, ['android']);
      final apk = info.files['android']!;
      expect(apk.name, 'CallRecorder.apk');
      expect(apk.bytes, 8);
      expect(apk.sha256, '${sha256.convert(utf8.encode('android!'))}');
    });

    test('is not made while the file is missing', () async {
      File('${dist.path}/CallRecorder.apk').deleteSync();
      await expectLater(
        describe(dist, version: '1.3.0', build: 4),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('is written with its signature, which fits the key', () async {
      final public = await makeKey(keyFile);
      await publish(dist, keyFile, version: '1.3.0', build: 4, trusted: public);
      final bytes = File('${dist.path}/update.json').readAsBytesSync();
      final signature = File('${dist.path}/update.json.sig').readAsStringSync();
      expect(await signedBy(bytes, signature, public), isTrue);
      final info = UpdateInfo.parse(bytes)!;
      expect(info.version, '1.3.0');
      expect(info.build, 4);
      expect(info.files, hasLength(1));
    });

    test('is not written with a key the apps do not trust', () async {
      await makeKey(keyFile);
      final other = await makeKey(File('${tmp.path}/other.key'));
      await expectLater(
        publish(dist, keyFile, version: '1.3.0', build: 4, trusted: other),
        throwsStateError,
      );
      expect(File('${dist.path}/update.json').existsSync(), isFalse);
      expect(File('${dist.path}/update.json.sig').existsSync(), isFalse);
    });

    test('is not written without the key', () async {
      await expectLater(
        publish(dist, keyFile, version: '1.3.0', build: 4, trusted: 'x'),
        throwsA(isA<FileSystemException>()),
      );
      expect(File('${dist.path}/update.json').existsSync(), isFalse);
    });

    test('is not written for a version that is no version', () async {
      final public = await makeKey(keyFile);
      await expectLater(
        publish(dist, keyFile, version: 'v1', build: 4, trusted: public),
        throwsFormatException,
      );
      expect(File('${dist.path}/update.json').existsSync(), isFalse);
    });
  });
  group('what is new in a release', () {
    const three = {
      'en': ['Copy a text from its notification', 'Faster search'],
      'ru': ['Копирование текста из уведомления', 'Быстрый поиск'],
      'sr': ['Kopiranje teksta iz obaveštenja', 'Brža pretraga'],
    };

    File list(Object? content) => File('${tmp.path}/whats_new.json')
      ..writeAsStringSync(content is String ? content : jsonEncode(content));

    /// The message of the refusal, which must say what is wrong.
    String refusal(Object? content, {String version = '1.5.0'}) {
      try {
        newsOf(list(content), version);
      } on FormatException catch (e) {
        return e.message;
      }
      fail('was taken: $content');
    }

    test('is taken from the list, by version', () {
      final file = list({
        '1.4.0': {
          'en': ['Old'],
          'ru': ['Старое'],
          'sr': ['Staro'],
        },
        '1.5.0': three,
      });
      expect(newsOf(file, '1.5.0'), three);
      expect(newsOf(file, '1.4.0')['ru'], ['Старое']);
    });

    test('must be written for the version: without lines nothing is '
        'signed', () {
      expect(refusal({'1.4.0': three}), contains('1.5.0'));
      expect(refusal(<String, Object?>{}), contains('1.5.0'));
    });

    test('must be there in every language of the app', () {
      expect(kNewsLanguages, ['en', 'ru', 'sr']);
      for (final missing in kNewsLanguages) {
        final entry = {...three}..remove(missing);
        expect(refusal({'1.5.0': entry}), contains('"$missing"'));
        expect(
          refusal({
            '1.5.0': {...three, missing: <String>[]},
          }),
          contains('"$missing"'),
        );
      }
    });

    test('is refused in a language the app does not have', () {
      expect(
        refusal({
          '1.5.0': {
            ...three,
            'rs': ['Jedan'],
          },
        }),
        contains('"rs"'),
      );
    });

    test('is at most five lines', () {
      final five = [for (var i = 1; i <= kNewsMost; i++) 'Line $i'];
      expect(
        newsOf(
          list({
            '1.5.0': {...three, 'ru': five},
          }),
          '1.5.0',
        )['ru'],
        five,
      );
      final message = refusal({
        '1.5.0': {
          ...three,
          'ru': [...five, 'One too many'],
        },
      });
      expect(message, contains('"ru"'));
      expect(message, contains('$kNewsMost'));
    });

    test('a line is at most 120 signs', () {
      final longest = 'я' * kNewsLineLength;
      expect(
        newsOf(
          list({
            '1.5.0': {
              ...three,
              'ru': [longest],
            },
          }),
          '1.5.0',
        )['ru'],
        [longest],
      );
      final message = refusal({
        '1.5.0': {
          ...three,
          'ru': ['Короткая', '$longestя'],
        },
      });
      expect(message, contains('"ru"'));
      expect(message, contains('line 2'));
      expect(message, contains('$kNewsLineLength'));
    });

    test('a line is text, says something, stands on one line and has no '
        'empty room around it', () {
      for (final bad in <Object?>[
        '',
        '   ',
        'Two\nlines',
        'A\ttab',
        ' Room before',
        'Room after ',
        'Two  spaces',
        5,
        null,
        ['A list'],
      ]) {
        final message = refusal({
          '1.5.0': {
            ...three,
            'sr': ['Dobro', bad],
          },
        });
        expect(message, contains('"sr"'), reason: '$bad');
        expect(message, contains('line 2'), reason: '$bad');
      }
    });

    test('is refused when the file is no such list', () {
      expect(refusal('not json'), contains('whats_new.json'));
      expect(refusal(['1.5.0']), contains('whats_new.json'));
      expect(refusal({'1.5.0': 'Copy a text'}), contains('1.5.0'));
      expect(
        refusal({
          '1.5.0': {...three, 'en': 'Copy a text'},
        }),
        contains('"en"'),
      );
      expect(
        () => newsOf(File('${tmp.path}/nothing.json'), '1.5.0'),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('goes into the file of the release', () async {
      final info = await describe(
        dist,
        version: '1.5.0',
        build: 6,
        news: three,
      );
      expect(info.news, three);
      expect((await describe(dist, version: '1.5.0', build: 6)).news, isEmpty);
    });

    test('is signed with the rest, and read back by the app as it was '
        'written', () async {
      final public = await makeKey(keyFile);
      await publish(
        dist,
        keyFile,
        version: '1.5.0',
        build: 6,
        trusted: public,
        news: three,
      );
      final bytes = File('${dist.path}/update.json').readAsBytesSync();
      final signature = File('${dist.path}/update.json.sig').readAsStringSync();
      expect(await signedBy(bytes, signature, public), isTrue);
      final info = UpdateInfo.parse(bytes)!;
      expect(info.news, three);
      expect(info.newsIn('sr'), three['sr']);
      expect(info.files, hasLength(1));
    });

    test('a release signed without it has a file as before', () async {
      final public = await makeKey(keyFile);
      await publish(dist, keyFile, version: '1.5.0', build: 6, trusted: public);
      final text = File('${dist.path}/update.json').readAsStringSync();
      expect(text, isNot(contains('news')));
    });

    test('lines the app would read otherwise than they are written are '
        'not signed', () async {
      final public = await makeKey(keyFile);
      await expectLater(
        publish(
          dist,
          keyFile,
          version: '1.5.0',
          build: 6,
          trusted: public,
          news: {
            'en': ['a' * (kNewsLineLength + 1)],
          },
        ),
        throwsFormatException,
      );
      expect(File('${dist.path}/update.json').existsSync(), isFalse);
      expect(File('${dist.path}/update.json.sig').existsSync(), isFalse);
    });

    test('the command line can name another list, or none', () {
      final (_, options) = splitArgs(['sign', '--news=/tmp/try.json']);
      expect(options, {'news': '/tmp/try.json'});
      expect(newsFile(null)!.path, '../tool/whats_new.json');
      expect(newsFile('/tmp/try.json')!.path, '/tmp/try.json');
      expect(newsFile('none'), isNull);
    });

    test('the list in the repository has lines for the version in the '
        'pubspec, and every version in it is as it must be', () {
      final file = File('../tool/whats_new.json');
      final (version, _) = versionOf(File('pubspec.yaml'));
      expect(newsOf(file, version).keys, kNewsLanguages);
      final all = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      for (final each in all.keys) {
        expect(() => versionFrom('$each+1'), returnsNormally, reason: each);
        expect(newsOf(file, each).keys, kNewsLanguages, reason: each);
      }
    });
  });

  group('the update code of the owner', () {
    late File codeFile;
    setUp(() => codeFile = File('${tmp.path}/keys/update-code'));

    test('is made once, kept for the owner alone, and reads as a code', () {
      makeCodeFile(codeFile);
      expect(codeFile.statSync().modeString(), 'rw-------');
      final code = codeIn(codeFile);
      expect(readCode(code), code);
      expect(codeFile.readAsStringSync().trim(), showCode(code));
    });

    test('is never made over one that is there: the apps people have use it', () {
      makeCodeFile(codeFile);
      final first = codeIn(codeFile);
      expect(() => makeCodeFile(codeFile), throwsStateError);
      expect(codeIn(codeFile), first);
    });

    test('a file that holds no code is an error, and so is none', () {
      expect(() => codeIn(codeFile), throwsA(isA<FileSystemException>()));
      codeFile.parent.createSync(recursive: true);
      codeFile.writeAsStringSync('not a code\n');
      expect(() => codeIn(codeFile), throwsFormatException);
    });
  });

  group('the sealed file of a release', () {
    late File codeFile;
    late String public;

    setUp(() async {
      codeFile = File('${tmp.path}/keys/update-code');
      makeCodeFile(codeFile);
      public = await makeKey(keyFile);
      await publish(dist, keyFile, version: '1.8.0', build: 21, trusted: public);
    });

    test('is made from the signed file, and opens with the code to the same', () async {
      await seal(dist, codeFile, app: 'call-recorder', trusted: public);
      final sealed = File('${dist.path}/update.sealed').readAsBytesSync();
      final place = UpdatePlace('call-recorder', codeIn(codeFile));
      final (bytes, signature) = (await openInfo(sealed, place.key))!;
      expect(bytes, File('${dist.path}/update.json').readAsBytesSync());
      expect(await signedBy(bytes, signature, public), isTrue);
    });

    test('is not made from a file whose signature is not the trusted key\'s', () async {
      final other = await makeKey(File('${tmp.path}/other.key'));
      await expectLater(seal(dist, codeFile, app: 'call-recorder', trusted: other), throwsStateError);
      expect(File('${dist.path}/update.sealed').existsSync(), isFalse);
      expect(File('${dist.path}/update.locked').existsSync(), isFalse);
    });

    test('comes with the app file, locked: bytes that say nothing and unlock with the code to the same file', () async {
      await seal(dist, codeFile, app: 'call-recorder', trusted: public);
      final locked = File('${dist.path}/update.locked');
      final apk = File('${dist.path}/CallRecorder.apk').readAsBytesSync();
      expect(locked.lengthSync(), lockedLength(apk.length));
      expect(latin1.decode(locked.readAsBytesSync()).contains('android'), isFalse);
      expect(dist.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
      final into = Directory('${tmp.path}/again');
      await unseal(File('${dist.path}/update.sealed'), into, codeFile, app: 'call-recorder', trusted: public);
      final info = await unlock(locked, into, codeFile, app: 'call-recorder', trusted: public);
      expect(info.version, '1.8.0');
      expect(File('${into.path}/CallRecorder.apk').readAsBytesSync(), apk);
      expect(into.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
    });

    test('is not made when the app file is another than the signed one, or is not there', () async {
      final apk = File('${dist.path}/CallRecorder.apk');
      apk.writeAsStringSync('another!');
      await expectLater(seal(dist, codeFile, app: 'call-recorder', trusted: public), throwsStateError);
      apk.deleteSync();
      await expectLater(seal(dist, codeFile, app: 'call-recorder', trusted: public), throwsStateError);
      expect(File('${dist.path}/update.sealed').existsSync(), isFalse);
      expect(File('${dist.path}/update.locked').existsSync(), isFalse);
    });

    test('the locked file does not unlock with another code or for another app, and not beside files of another key', () async {
      await seal(dist, codeFile, app: 'call-recorder', trusted: public);
      final locked = File('${dist.path}/update.locked');
      final into = Directory('${tmp.path}/again');
      await unseal(File('${dist.path}/update.sealed'), into, codeFile, app: 'call-recorder', trusted: public);
      final another = File('${tmp.path}/another-code');
      makeCodeFile(another);
      await expectLater(unlock(locked, into, another, app: 'call-recorder', trusted: public), throwsFormatException);
      await expectLater(unlock(locked, into, codeFile, app: 'file-syncer', trusted: public), throwsFormatException);
      final other = await makeKey(File('${tmp.path}/other.key'));
      await expectLater(unlock(locked, into, codeFile, app: 'call-recorder', trusted: other), throwsStateError);
      expect(File('${into.path}/CallRecorder.apk').existsSync(), isFalse);
      expect(into.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
    });

    test('is not made without the code or without the signed file', () async {
      await expectLater(
        seal(dist, File('${tmp.path}/none'), app: 'call-recorder', trusted: public),
        throwsA(isA<FileSystemException>()),
      );
      File('${dist.path}/update.json.sig').deleteSync();
      await expectLater(
        seal(dist, codeFile, app: 'call-recorder', trusted: public),
        throwsA(isA<FileSystemException>()),
      );
      expect(File('${dist.path}/update.sealed').existsSync(), isFalse);
    });

    test('is opened again into the two files it was made from, and says which version it is', () async {
      await seal(dist, codeFile, app: 'call-recorder', trusted: public);
      final into = Directory('${tmp.path}/again');
      final info = await unseal(File('${dist.path}/update.sealed'), into, codeFile, app: 'call-recorder', trusted: public);
      expect(info.version, '1.8.0');
      expect(info.files['android']!.name, 'CallRecorder.apk');
      for (final name in ['update.json', 'update.json.sig']) {
        expect(File('${into.path}/$name').readAsBytesSync(), File('${dist.path}/$name').readAsBytesSync());
      }
    });

    test('does not open for another app, with another code, or when it is another key\'s', () async {
      await seal(dist, codeFile, app: 'call-recorder', trusted: public);
      final sealed = File('${dist.path}/update.sealed');
      final into = Directory('${tmp.path}/again');
      await expectLater(unseal(sealed, into, codeFile, app: 'file-syncer', trusted: public), throwsFormatException);
      final other = await makeKey(File('${tmp.path}/other.key'));
      await expectLater(unseal(sealed, into, codeFile, app: 'call-recorder', trusted: other), throwsStateError);
      final another = File('${tmp.path}/another-code');
      makeCodeFile(another);
      await expectLater(unseal(sealed, into, another, app: 'call-recorder', trusted: public), throwsFormatException);
      expect(into.existsSync(), isFalse);
    });
  });

  group('where a release goes', () {
    test('is calculated from the code, the app and the version, as the app calculates it', () {
      final codeFile = File('${tmp.path}/update-code')..writeAsStringSync('K7QD-M2XP-9RTA-HV4C\n');
      final at = whereIs(codeFile, app: 'call-recorder', place: 'https://bucket.s3.eu-central-1.amazonaws.com/', version: '1.8.0');
      expect(at, {
        'place': 'https://bucket.s3.eu-central-1.amazonaws.com/',
        'bucket': 'bucket',
        'region': 'eu-central-1',
        'folder': 'fd6a2265608da99065b0af3356b0dbe5',
        'info': 'fd6a2265608da99065b0af3356b0dbe5/021fd855b7408953ac6f3e937edc6349',
        'file': 'fd6a2265608da99065b0af3356b0dbe5/48d8e7b84310cee35fb8c8f756efdf3f',
      });
      expect(at.values.any((v) => v.contains('K7QD')), isFalse, reason: 'the code itself is never printed');
    });

    test('a place that is no such storage has no bucket to name', () {
      final codeFile = File('${tmp.path}/update-code')..writeAsStringSync('K7QD-M2XP-9RTA-HV4C\n');
      final at = whereIs(codeFile, app: 'call-recorder', place: 'http://127.0.0.1:8899/', version: '1.8.0');
      expect(at['bucket'], '');
      expect(at['region'], '');
      expect(at['file'], startsWith('fd6a2265608da99065b0af3356b0dbe5/'));
      expect(at.containsKey('link'), isFalse, reason: 'the locked file is no link to send to anybody');
    });

    test('the options of the new commands are known', () {
      final (words, options) = splitArgs(['where', '--of=1.8.0', '--code=/x', '--app=a', '--place=https://p/']);
      expect(words, ['where']);
      expect(options, {'of': '1.8.0', 'code': '/x', 'app': 'a', 'place': 'https://p/'});
    });
  });
}
