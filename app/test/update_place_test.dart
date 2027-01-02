import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:callrec/update_place.dart';
import 'package:flutter_test/flutter_test.dart';

String hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  const code = 'K7QDM2XP9RTAHV4C';

  group('the update code', () {
    test('is read as it is shown', () {
      expect(readCode('K7QD-M2XP-9RTA-HV4C'), code);
      expect(showCode(code), 'K7QD-M2XP-9RTA-HV4C');
    });

    test('is read however a messenger or a hand writes it', () {
      expect(readCode('k7qd m2xp 9rta hv4c'), code);
      expect(readCode('  K7QD–M2XP—9RTA_HV4C\n'), code);
      expect(readCode('K7QDM2XP9RTAHV4C'), code);
      expect(readCode('k7qd-m2xp\n9rta-hv4c'), code);
      expect(readCode('\u200bK7QD-M2XP-9RTA-HV4C\u00a0'), code);
    });

    test('takes the letters that look like digits for those digits', () {
      expect(readCode('OOOO-IIII-LLLL-oilO'), '0000111111110110');
    });

    test('is nothing when it is not 16 of its signs', () {
      expect(readCode(''), isNull);
      expect(readCode(null), isNull);
      expect(readCode(7), isNull);
      expect(readCode('K7QD-M2XP-9RTA-HV4'), isNull);
      expect(readCode('K7QD-M2XP-9RTA-HV4CC'), isNull);
      expect(readCode('K7QD-M2XP-9RTA-HV4U'), isNull);
      expect(readCode('K7QD-M2XP-9RTA-HV4!'), isNull);
      expect(readCode('К7QD-M2XP-9RTA-HV4C'), isNull, reason: 'a Cyrillic К is no K');
    });

    test('a made one has 16 of the signs and reads back', () {
      final made = makeCode();
      expect(made, hasLength(16));
      expect(made.split('').every(kCodeSigns.contains), isTrue);
      expect(readCode(showCode(made)), made);
    });

    test('two made ones are two codes', () {
      expect(makeCode(), isNot(makeCode()));
      expect(makeCode(Random(1)), makeCode(Random(1)));
    });
  });

  group('what is calculated from the app and the code', () {
    final place = UpdatePlace('call-recorder', code);

    test('is the same on the Mac that publishes and in the app: fixed values', () {
      expect(place.folder, 'fd6a2265608da99065b0af3356b0dbe5');
      expect(place.name, '021fd855b7408953ac6f3e937edc6349');
      expect(hex(place.key), '4d18e97dec5f7fe32696cd6d6f6d1f2111f3c7031536daf9521d741182cd3937');
      expect(place.fileName('1.8.0'), '48d8e7b84310cee35fb8c8f756efdf3f');
      expect(place.fileName('1.8.1'), '185e53aa007bf31423eb187ee50164d9');
      expect(hex(place.fileKey('1.8.0')), 'b5b68b1d179ca274effaa740b7f8ed9edc34f349afb870eefc1bda03ffb675ee');
      expect(hex(place.fileKey('1.8.1')), '43216bf13ea4e39f0f694bdee9ac1ce3bdb6ea1f2ef6fe38e009e28e7d122f9a');
    });

    test('another app with the same code shares nothing with it', () {
      final other = UpdatePlace('file-syncer', code);
      expect(other.folder, '5948e5051b73881f0da35f7fd47a55a8');
      expect(other.name, '568653832a3e3bbc9433b24a64a30d44');
      expect(hex(other.key), '4da5289e26349fd2f2479a71006dc3fbb68e9940de30e791ca96848c3fdda38e');
      expect(other.fileName('1.8.0'), 'ac238be36054c142d26b438d95470bf6');
      expect(hex(other.fileKey('1.8.0')), '8f3f1526e59b865775df086fb8aab29ae37df8147b9151711c7edb2642b5e914');
    });

    test('another code gives other values', () {
      final other = UpdatePlace('call-recorder', 'K7QDM2XP9RTAHV4D');
      expect(other.folder, isNot(place.folder));
      expect(other.name, isNot(place.name));
      expect(hex(other.key), isNot(hex(place.key)));
      expect(other.fileName('1.8.0'), isNot(place.fileName('1.8.0')));
      expect(hex(other.fileKey('1.8.0')), isNot(hex(place.fileKey('1.8.0'))));
    });

    test('the addresses are in the app\'s folder of the place', () {
      const at = 'https://bucket.example/';
      expect('${place.infoAddress(at)}', 'https://bucket.example/fd6a2265608da99065b0af3356b0dbe5/021fd855b7408953ac6f3e937edc6349');
      expect(
        '${place.fileAddress(at, '1.8.0')}',
        'https://bucket.example/fd6a2265608da99065b0af3356b0dbe5/48d8e7b84310cee35fb8c8f756efdf3f',
      );
    });
  });

  group('the sealed file', () {
    final key = UpdatePlace('call-recorder', code).key;
    final info = utf8.encode('{"version": "1.8.0", "build": 21}\n');
    final signature = base64.encode(List.generate(64, (i) => i));

    test('opens with the key to what was sealed', () async {
      final sealed = await sealInfo(info, signature, key);
      final (opened, signed) = (await openInfo(sealed, key))!;
      expect(opened, info);
      expect(signed, signature);
    });

    test('says nothing to somebody without the key', () async {
      final sealed = await sealInfo(info, signature, key);
      expect(latin1.decode(sealed).contains('version'), isFalse);
      expect(latin1.decode(sealed).contains('1.8.0'), isFalse);
      expect(sealed.length, 1 + 12 + 64 + info.length + 16);
    });

    test('is other bytes every time it is made', () async {
      expect(await sealInfo(info, signature, key), isNot(await sealInfo(info, signature, key)));
    });

    test('does not open with another key', () async {
      final sealed = await sealInfo(info, signature, key);
      expect(await openInfo(sealed, UpdatePlace('call-recorder', 'K7QDM2XP9RTAHV4D').key), isNull);
      expect(await openInfo(sealed, UpdatePlace('file-syncer', code).key), isNull);
    });

    test('does not open when a byte was changed, wherever', () async {
      final sealed = await sealInfo(info, signature, key);
      for (final at in [0, 1, 12, 13, 40, sealed.length - 17, sealed.length - 1]) {
        final changed = [...sealed]..[at] ^= 1;
        expect(await openInfo(changed, key), isNull, reason: 'byte $at');
      }
    });

    test('that is too short, empty or something else is nothing', () async {
      final sealed = await sealInfo(info, signature, key);
      expect(await openInfo(const [], key), isNull);
      expect(await openInfo(sealed.sublist(0, 50), key), isNull);
      expect(await openInfo(utf8.encode('<html>Access Denied</html>' * 10), key), isNull);
    });

    test('is not made with a signature that is none', () async {
      expect(() => sealInfo(info, 'no signature', key), throwsFormatException);
      expect(() => sealInfo(info, base64.encode([1, 2, 3]), key), throwsFormatException);
    });
  });

  group('the locked file', () {
    final key = UpdatePlace('call-recorder', code).fileKey('1.8.0');

    /// [all] as it comes over a line: in chunks of [size] bytes.
    Stream<List<int>> coming(List<int> all, [int size = 1000]) async* {
      for (var i = 0; i < all.length; i += size) {
        yield all.sublist(i, min(i + size, all.length));
      }
    }

    Future<Uint8List> whole(Stream<List<int>> stream) async {
      final all = BytesBuilder();
      await stream.forEach(all.add);
      return all.takeBytes();
    }

    List<int> file(int length) => List.generate(length, (i) => (i * 7 + i ~/ 251) & 0xff);
    Future<Uint8List> lock(List<int> clear) => whole(lockFile(coming(clear, 7777), key));

    test('unlocks with the key to the file it was made from, whatever its length and however it comes', () async {
      for (final length in [0, 1, 1000, kLockPiece - 1, kLockPiece, kLockPiece + 1, 3 * kLockPiece, 200000]) {
        final clear = file(length);
        final locked = await lock(clear);
        expect(locked.length, lockedLength(length), reason: '$length bytes');
        for (final size in [1 << 20, 4096, 997]) {
          expect(await whole(unlockFile(coming(locked, size), key)), clear, reason: '$length bytes in chunks of $size');
        }
      }
    });

    test('says nothing to somebody without the key, not even what it is', () async {
      final clear = utf8.encode('an app file, version 1.8.0 ' * 5000);
      final locked = latin1.decode(await lock(clear));
      expect(locked.contains('app file'), isFalse);
      expect(locked.contains('1.8.0'), isFalse);
    });

    test('is other bytes every time it is made', () async {
      final clear = file(5000);
      final first = await lock(clear);
      final second = await lock(clear);
      expect(first, isNot(second));
      expect(first.sublist(16), isNot(second.sublist(16)), reason: 'not only the first bytes differ');
    });

    test('does not unlock with another code, for another app or for another version', () async {
      final locked = await lock(file(5000));
      for (final other in [
        UpdatePlace('call-recorder', 'K7QDM2XP9RTAHV4D').fileKey('1.8.0'),
        UpdatePlace('file-syncer', code).fileKey('1.8.0'),
        UpdatePlace('call-recorder', code).fileKey('1.8.1'),
        UpdatePlace('call-recorder', code).key,
      ]) {
        await expectLater(whole(unlockFile(coming(locked), other)), throwsFormatException);
      }
    });

    test('does not unlock when a byte was changed, wherever', () async {
      final locked = await lock(file(2 * kLockPiece + 500));
      for (final at in [0, 15, 16, 5000, 16 + kLockPiece + 3, 16 + kLockPiece + 16, locked.length - 17, locked.length - 1]) {
        final changed = Uint8List.fromList(locked)..[at] ^= 1;
        await expectLater(whole(unlockFile(coming(changed, 50000), key)), throwsFormatException, reason: 'byte $at');
      }
    });

    test('that was cut short does not pass for a whole one, even at the end of a piece', () async {
      final locked = await lock(file(2 * kLockPiece + 500));
      final piece = kLockPiece + 16;
      for (final length in [0, 10, 16, 16 + 15, 16 + piece, 16 + 2 * piece, locked.length - 1]) {
        await expectLater(whole(unlockFile(coming(locked.sublist(0, length), 50000), key)), throwsFormatException, reason: '$length bytes');
      }
    });

    test('with its pieces in another order, or with more after its end, does not unlock', () async {
      final locked = await lock(file(2 * kLockPiece + 500));
      final piece = kLockPiece + 16;
      final swapped = [...locked.sublist(0, 16), ...locked.sublist(16 + piece, 16 + 2 * piece), ...locked.sublist(16, 16 + piece), ...locked.sublist(16 + 2 * piece)];
      await expectLater(whole(unlockFile(coming(swapped, 50000), key)), throwsFormatException);
      await expectLater(whole(unlockFile(coming([...locked, 0], 50000), key)), throwsFormatException);
      await expectLater(whole(unlockFile(coming(utf8.encode('<html>Access Denied</html>' * 10)), key)), throwsFormatException);
    });
  });
}
