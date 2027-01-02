/// Where an app's updates are when they are not public: in a storage
/// whose files are read by exact address and cannot be listed, at
/// addresses that only somebody with the app's update code can
/// calculate.
///
/// Plain Dart, no Flutter, and nothing in it is about one app: the app's
/// name, the place and the code are handed in, so that several apps live
/// side by side in one storage and share nothing. `tool/update_file.dart`
/// calculates and seals with the same code the app reads with.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as sums;
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// The storage of all the owner's apps: its address, ending in a slash.
/// Empty: the app has no such place. A build made only to try the updater
/// can look elsewhere (`--dart-define`); the packaging scripts never set
/// that.
const String kUpdatePlace = String.fromEnvironment(
  'CR_UPDATE_PLACE',
  defaultValue: 'https://au-b0ccf2bbd923c0f51692.s3.eu-north-1.amazonaws.com/',
);

/// This app's name in the storage. It goes into everything that is
/// calculated: another app gets other addresses and another key from the
/// same code.
const String kUpdateApp = 'call-recorder';

/// The signs a code is made of: digits and capital letters, without the
/// letters that look like a digit or like each other (I, L, O, U).
const String kCodeSigns = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// How many signs a code has: 80 bits, far beyond guessing.
const int kCodeLength = 16;

/// What people put between the groups of a code, and what a messenger
/// adds around a pasted one.
final _between = RegExp(r'[\s\u00a0\u200b\u200c\u200d\u2060\ufeff\-\u2010-\u2015_]');
final _code = RegExp('^[$kCodeSigns]{$kCodeLength}\$');

/// The code in what somebody [typed] or pasted: its 16 signs, or `null`
/// when that is no code. Small letters, spaces and dashes are fine, and a
/// letter that looks like a digit is taken for it (O for 0, I and L for 1).
String? readCode(Object? typed) {
  if (typed is! String) return null;
  final signs = typed
      .replaceAll(_between, '')
      .toUpperCase()
      .replaceAll('O', '0')
      .replaceAll(RegExp('[IL]'), '1');
  return _code.hasMatch(signs) ? signs : null;
}

/// [code] as people read it: in groups of four, `K7QD-M2XP-9RTA-HV4C`.
String showCode(String code) => [
  for (var i = 0; i < code.length; i += 4) code.substring(i, min(i + 4, code.length)),
].join('-');

/// A new code. Only the tool that publishes makes one.
String makeCode([Random? random]) {
  final from = random ?? Random.secure();
  return [
    for (var i = 0; i < kCodeLength; i++) kCodeSigns[from.nextInt(kCodeSigns.length)],
  ].join();
}

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// What is calculated from an app's name and its code: the app's folder
/// in the storage, the name of the sealed file that says which version is
/// the newest, the key that opens it, and for each version the name of
/// its locked file and the key that unlocks it.
///
/// Each is a one-way sum of its own (HMAC-SHA256 with the code as the
/// key), so that none tells anything about another: somebody who learns
/// the address of one file can calculate no other address and no key.
class UpdatePlace {
  UpdatePlace(this.app, this.code)
    : folder = _hex(_sum(code, 'folder', app).sublist(0, 16)),
      name = _hex(_sum(code, 'name', app).sublist(0, 16)),
      key = List.unmodifiable(_sum(code, 'key', app));

  /// The app's name in the storage, e.g. `call-recorder`.
  final String app;

  /// The code, as [readCode] gives it.
  final String code;

  /// The app's folder: everything of this app with this code is in it.
  final String folder;

  /// The name of the sealed file in [folder].
  final String name;

  /// The 32 bytes that open the sealed file.
  final List<int> key;

  static List<int> _sum(String code, String label, String app, [String? version]) =>
      sums.Hmac(sums.sha256, utf8.encode(code)).convert(
        utf8.encode('app-updates/1/$label/$app${version == null ? '' : '/$version'}'),
      ).bytes;

  /// The name, in [folder], of the locked file of [version] ("1.8.0").
  /// It says nothing about what the file is.
  String fileName(String version) =>
      _hex(_sum(code, 'version', app, version).sublist(0, 16));

  /// The 32 bytes that unlock the file of [version].
  List<int> fileKey(String version) => _sum(code, 'lock', app, version);

  /// The address of the sealed file in the storage at [place].
  Uri infoAddress(String place) => Uri.parse('$place$folder/$name');

  /// The address of the locked file of [version].
  Uri fileAddress(String place, String version) =>
      Uri.parse('$place$folder/${fileName(version)}');
}

/// How a sealed file is laid out: this byte, the nonce, what is sealed,
/// and the sum that says nothing was changed.
const int _layout = 1;
const int _nonceLength = 12;
const int _macLength = 16;
const int _signatureLength = 64;

final _cipher = const DartChacha20.poly1305Aead();

/// Seals the published file [info] and its [signature] (base64, as the
/// file beside it has it) with [key]: bytes that say nothing to anybody
/// without the key, not even what kind of thing they are. Other bytes
/// every time.
Future<List<int>> sealInfo(
  List<int> info,
  String signature,
  List<int> key, {
  Random? random,
}) async {
  final List<int> signed;
  try {
    signed = base64.decode(signature.trim());
  } on FormatException {
    throw const FormatException('That is no signature');
  }
  if (signed.length != _signatureLength) {
    throw const FormatException('That is no signature');
  }
  final from = random ?? Random.secure();
  final nonce = [for (var i = 0; i < _nonceLength; i++) from.nextInt(256)];
  final box = await _cipher.encrypt(
    [...signed, ...info],
    secretKey: SecretKey(key),
    nonce: nonce,
    aad: const [_layout],
  );
  return [_layout, ...box.nonce, ...box.cipherText, ...box.mac.bytes];
}

/// What [sealed] holds: the published file and its signature (base64),
/// or `null` when it does not open with [key] or was changed. Whether
/// the signature is the owner's is the reader's to check next: everybody
/// with the code has the key.
Future<(List<int>, String)?> openInfo(List<int> sealed, List<int> key) async {
  const least = 1 + _nonceLength + _signatureLength + _macLength;
  if (sealed.length <= least || sealed.first != _layout) return null;
  try {
    final clear = await _cipher.decrypt(
      SecretBox(
        sealed.sublist(1 + _nonceLength, sealed.length - _macLength),
        nonce: sealed.sublist(1, 1 + _nonceLength),
        mac: Mac(sealed.sublist(sealed.length - _macLength)),
      ),
      secretKey: SecretKey(key),
      aad: const [_layout],
    );
    return (
      clear.sublist(_signatureLength),
      base64.encode(clear.sublist(0, _signatureLength)),
    );
  } catch (_) {
    return null;
  }
}

/// How a locked file is laid out: [_saltLength] bytes that are other
/// every time, then the file in pieces of [kLockPiece] bytes, each
/// sealed by itself and followed by its sum. The last piece says that it
/// is the last, so that a file cut short does not pass for a whole one.
const int kLockPiece = 64 * 1024;
const int _saltLength = 16;

/// How long the locked file of a file of [clear] bytes is.
int lockedLength(int clear) {
  final pieces = clear == 0 ? 1 : (clear + kLockPiece - 1) ~/ kLockPiece;
  return _saltLength + clear + pieces * _macLength;
}

/// The key of one locked file: another for every salt, so that a version
/// that is locked twice never uses the same key and count twice.
SecretKey _fileSecret(List<int> key, List<int> salt) =>
    SecretKey(sums.Hmac(sums.sha256, key).convert(salt).bytes);

List<int> _pieceNonce(int index, bool last) => [
  0, 0, 0,
  for (var shift = 56; shift >= 0; shift -= 8) (index >> shift) & 0xff,
  last ? 1 : 0,
];

/// Cuts [bytes] into pieces of [size], the last one as long as what is
/// left (empty only for an empty stream) and marked as the last.
Stream<(Uint8List, bool)> _pieces(Stream<List<int>> bytes, int size) async* {
  var held = Uint8List(0);
  await for (final chunk in bytes) {
    if (chunk.isEmpty) continue;
    final all = Uint8List(held.length + chunk.length)
      ..setRange(0, held.length, held)
      ..setRange(held.length, held.length + chunk.length, chunk);
    var from = 0;
    // A full piece goes out only when more follows it: the last one is
    // known at the end.
    while (all.length - from > size) {
      yield (Uint8List.sublistView(all, from, from + size), false);
      from += size;
    }
    held = Uint8List.sublistView(all, from);
  }
  yield (held, true);
}

/// Locks the file [clear] with [key]: bytes that say nothing to anybody
/// without the key, not even what kind of file it is. Other bytes every
/// time.
Stream<List<int>> lockFile(
  Stream<List<int>> clear,
  List<int> key, {
  Random? random,
}) async* {
  final from = random ?? Random.secure();
  final salt = [for (var i = 0; i < _saltLength; i++) from.nextInt(256)];
  final secret = _fileSecret(key, salt);
  yield salt;
  var index = 0;
  await for (final (piece, last) in _pieces(clear, kLockPiece)) {
    final box = await _cipher.encrypt(
      piece,
      secretKey: secret,
      nonce: _pieceNonce(index++, last),
    );
    yield box.cipherText;
    yield box.mac.bytes;
  }
}

/// The file that [locked] holds, as it comes. A [FormatException] when
/// it does not open with [key], was changed, or was cut short: what came
/// before that must then be thrown away.
Stream<List<int>> unlockFile(Stream<List<int>> locked, List<int> key) async* {
  const wrong = FormatException('The locked file does not open');
  SecretKey? secret;
  var index = 0;

  // The salt is cut off the front first; the rest goes on in pieces.
  Stream<List<int>> afterSalt() async* {
    final salt = <int>[];
    await for (final chunk in locked) {
      if (secret != null) {
        yield chunk;
        continue;
      }
      final need = _saltLength - salt.length;
      if (chunk.length < need) {
        salt.addAll(chunk);
        continue;
      }
      salt.addAll(chunk.sublist(0, need));
      secret = _fileSecret(key, salt);
      if (chunk.length > need) yield chunk.sublist(need);
    }
  }

  await for (final (piece, last) in _pieces(afterSalt(), kLockPiece + _macLength)) {
    final with_ = secret;
    if (with_ == null || piece.length < _macLength) throw wrong;
    final body = piece.length - _macLength;
    try {
      yield await _cipher.decrypt(
        SecretBox(
          Uint8List.sublistView(piece, 0, body),
          nonce: _pieceNonce(index++, last),
          mac: Mac(Uint8List.sublistView(piece, body)),
        ),
        secretKey: with_,
      );
    } on SecretBoxAuthenticationError {
      throw wrong;
    }
  }
}
