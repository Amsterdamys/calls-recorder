// Makes the two small files that tell the installed apps of a new
// version: update.json and update.json.sig (RELEASING.md).
//
//   dart run tool/update_file.dart key          once: makes the key
//   dart run tool/update_file.dart sign [dist]  for every release
//
// The key signs every update. It is made once, lies outside the
// repository and is never printed; only its public half is, which is
// built into the app (lib/update_info.dart).
//
// To try the updater without publishing (RELEASING.md), both commands
// take --key=FILE (another key than the real one), and sign also takes
// --trust=PUBLIC (the public half a try-out build was given) and
// --version=1.3.0+4 (instead of the pubspec's).
//
// For the updates that are not public (lib/update_place.dart,
// RELEASING.md):
//
//   dart run tool/update_file.dart code           once: makes the update code
//   dart run tool/update_file.dart seal [dist]    seals update.json and its signature into update.sealed,
//                                                 and locks the app file into update.locked
//   dart run tool/update_file.dart where          where the release goes in the storage
//   dart run tool/update_file.dart unseal FILE DIR  opens a sealed file into its two files
//   dart run tool/update_file.dart unlock FILE DIR  unlocks a locked app file beside the two files in DIR
//   dart run tool/update_file.dart look           asks the storage as an app with the code does, and fetches the file
//
// The code is never printed. These take --code=FILE (another code than
// the real one), --app=NAME, --place=URL, and where also --of=1.8.0
// (another version than the pubspec's).
//
// sign also puts into the file what is new in the version: a few lines
// in each language of the app, which the installed apps show when they
// offer it. They are written by version in ../tool/whats_new.json;
// --news=FILE names another list, --news=none signs without lines.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:callrec/lang_codes.dart';
import 'package:callrec/update_info.dart';
import 'package:callrec/update_place.dart';
import 'package:callrec/update_private.dart';

/// The published files, by the system they are for.
const Map<String, String> kReleaseFiles = {
  'android': 'CallRecorder.apk',
};

/// Where the key lies on the build Mac, beside the key that signs the
/// Android app.
File defaultKeyFile() => File(
  '${Platform.environment['HOME']}/.config/call-recorder/update-signing.key',
);

/// Makes the key and writes it to [file], readable by its owner alone;
/// gives back its public half, in base64. Never over a key that is
/// there: the apps people have trust the first one.
Future<String> makeKey(File file) async {
  if (file.existsSync()) {
    throw StateError(
      'There is a key already. The published apps trust it: making another '
      'would cut them off from every later version.',
    );
  }
  final random = Random.secure();
  final seed = [for (var i = 0; i < 32; i++) random.nextInt(256)];
  file.parent.createSync(recursive: true);
  // Made empty and closed to others first, filled after.
  file.writeAsStringSync('', flush: true);
  final closed = Process.runSync('/bin/chmod', ['600', file.path]);
  if (closed.exitCode != 0) {
    file.deleteSync();
    throw FileSystemException(
      'The key file cannot be closed to others',
      file.path,
    );
  }
  file.writeAsStringSync('${base64.encode(seed)}\n', flush: true);
  return publicKeyOf(seed);
}

/// The version and its number in a `pubspec.yaml` ("version: 1.3.0+4").
(String, int) versionOf(File pubspec) {
  final found = pubspec
      .readAsLinesSync()
      .map(RegExp(r'^version:\s*(\S+)\s*$').firstMatch)
      .nonNulls
      .firstOrNull;
  if (found == null) {
    throw FormatException('No "version: 1.2.3+4" in ${pubspec.path}');
  }
  return versionFrom(found.group(1)!);
}

/// The version and its number in "1.3.0+4".
(String, int) versionFrom(String text) {
  final found = RegExp(r'^(\d+\.\d+\.\d+)\+(\d+)$').firstMatch(text);
  if (found == null) {
    throw FormatException('"$text" is not a version like 1.2.3+4');
  }
  return (found.group(1)!, int.parse(found.group(2)!));
}

/// The options the tool knows.
const Set<String> kOptions = {
  'key',
  'trust',
  'version',
  'news',
  'code',
  'app',
  'place',
  'of',
};

/// The name of the sealed file in `dist/`. In the storage it has a
/// calculated name.
const String kSealedName = 'update.sealed';

/// The name of the locked app file in `dist/`. In the storage it has a
/// calculated name too.
const String kLockedName = 'update.locked';

/// Where the update code lies on the build Mac, beside the key that
/// signs updates.
File defaultCodeFile() => File(
  '${Platform.environment['HOME']}/.config/call-recorder/update-code',
);

/// Writes [text] to [file], readable by its owner alone.
void _writeClosed(File file, String text) {
  file.parent.createSync(recursive: true);
  // Made empty and closed to others first, filled after.
  file.writeAsStringSync('', flush: true);
  final closed = Process.runSync('/bin/chmod', ['600', file.path]);
  if (closed.exitCode != 0) {
    file.deleteSync();
    throw FileSystemException('The file cannot be closed to others', file.path);
  }
  file.writeAsStringSync(text, flush: true);
}

/// Makes the update code and writes it to [file], readable by its owner
/// alone. Never over a code that is there: the apps people have use it.
void makeCodeFile(File file) {
  if (file.existsSync()) {
    throw StateError(
      'There is a code already. The people who have the app use it: '
      'replace it only to cut somebody off (tool/release.sh --new-code).',
    );
  }
  _writeClosed(file, '${showCode(makeCode())}\n');
}

/// The code in [file], as the app reads a typed one.
String codeIn(File file) {
  final code = readCode(file.readAsStringSync());
  if (code == null) {
    throw FormatException('${file.path} holds no update code');
  }
  return code;
}

/// Seals `update.json` and its signature in [dist] into [kSealedName],
/// and locks the app file they are about into [kLockedName], for the
/// apps with the code in [codeFile]. Nothing is written unless the apps
/// will take it: both open again to the same files, signed with the key
/// they trust ([trusted], its public half).
Future<void> seal(
  Directory dist,
  File codeFile, {
  String app = kUpdateApp,
  String trusted = kUpdateKey,
}) async {
  final place = UpdatePlace(app, codeIn(codeFile));
  final bytes = File('${dist.path}/$kUpdateInfoName').readAsBytesSync();
  final signature = File('${dist.path}/$kUpdateSignatureName')
      .readAsStringSync();
  final info = UpdateInfo.parse(bytes);
  if (!await signedBy(bytes, signature, trusted) || info == null) {
    throw StateError(
      'The file in ${dist.path} is not one the published apps would take. '
      'Nothing was sealed.',
    );
  }
  final about = info.files['android'];
  final apk = File('${dist.path}/${about?.name}');
  if (about == null ||
      !apk.existsSync() ||
      apk.lengthSync() != about.bytes ||
      '${await sha256.bind(apk.openRead()).first}' != about.sha256) {
    throw StateError(
      'The app file in ${dist.path} is not the one the signed file is '
      'about. Nothing was sealed.',
    );
  }
  final sealed = await sealInfo(bytes, signature, place.key);
  final again = await openInfo(sealed, place.key);
  if (again == null ||
      base64.encode(again.$1) != base64.encode(bytes) ||
      !await signedBy(again.$1, again.$2, trusted)) {
    throw StateError('The sealed file does not open again. Nothing was kept.');
  }
  final key = place.fileKey(info.version);
  final part = File('${dist.path}/$kLockedName.part');
  try {
    await lockFile(apk.openRead(), key).pipe(part.openWrite());
    final Digest again;
    try {
      again = await sha256.bind(unlockFile(part.openRead(), key)).first;
    } on FormatException {
      throw StateError('The locked file does not open again. Nothing was kept.');
    }
    if (part.lengthSync() != lockedLength(about.bytes) ||
        '$again' != about.sha256) {
      throw StateError('The locked file does not open again. Nothing was kept.');
    }
    part.renameSync('${dist.path}/$kLockedName');
  } finally {
    if (part.existsSync()) part.deleteSync();
  }
  File('${dist.path}/$kSealedName').writeAsBytesSync(sealed, flush: true);
}

/// Unlocks the app file [locked] with the code in [codeFile] and writes
/// it into [dir], beside the `update.json` and its signature that are
/// there (as [unseal] leaves them) and say which version it is. Nothing
/// is kept unless it is the file they are about.
Future<UpdateInfo> unlock(
  File locked,
  Directory dir,
  File codeFile, {
  String app = kUpdateApp,
  String trusted = kUpdateKey,
}) async {
  final place = UpdatePlace(app, codeIn(codeFile));
  final bytes = File('${dir.path}/$kUpdateInfoName').readAsBytesSync();
  final signature = File('${dir.path}/$kUpdateSignatureName')
      .readAsStringSync();
  final info = UpdateInfo.parse(bytes);
  final about = info?.files['android'];
  if (info == null || about == null || !await signedBy(bytes, signature, trusted)) {
    throw StateError(
      'The file in ${dir.path} is not signed with the key the apps trust',
    );
  }
  final part = File('${dir.path}/${about.name}.part');
  try {
    final sum = _Taken();
    final hasher = sha256.startChunkedConversion(sum);
    final out = part.openWrite();
    try {
      await for (final chunk in unlockFile(
        locked.openRead(),
        place.fileKey(info.version),
      )) {
        hasher.add(chunk);
        out.add(chunk);
      }
    } on FormatException {
      throw FormatException('${locked.path} does not open with this code');
    } finally {
      await out.close();
    }
    hasher.close();
    if (part.lengthSync() != about.bytes || '${sum.value}' != about.sha256) {
      throw StateError(
        '${locked.path} opens, but is not the file of version ${info.version}',
      );
    }
    part.renameSync('${dir.path}/${about.name}');
  } finally {
    if (part.existsSync()) part.deleteSync();
  }
  return info;
}

class _Taken implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

/// Opens the sealed file [sealed] with the code in [codeFile] and writes
/// `update.json` and its signature into [into]; gives back what it says.
/// Nothing is written unless it opens and is signed with [trusted].
Future<UpdateInfo> unseal(
  File sealed,
  Directory into,
  File codeFile, {
  String app = kUpdateApp,
  String trusted = kUpdateKey,
}) async {
  final place = UpdatePlace(app, codeIn(codeFile));
  final opened = await openInfo(sealed.readAsBytesSync(), place.key);
  if (opened == null) {
    throw FormatException('${sealed.path} does not open with this code');
  }
  final (bytes, signature) = opened;
  final info = UpdateInfo.parse(bytes);
  if (info == null || !await signedBy(bytes, signature, trusted)) {
    throw StateError(
      '${sealed.path} opens, but is not signed with the key the apps trust',
    );
  }
  into.createSync(recursive: true);
  File('${into.path}/$kUpdateInfoName').writeAsBytesSync(bytes, flush: true);
  File('${into.path}/$kUpdateSignatureName')
      .writeAsStringSync('$signature\n', flush: true);
  return info;
}

final _bucket = RegExp(r'^https://([a-z0-9][a-z0-9-]+)\.s3\.([a-z0-9-]+)\.amazonaws\.com/$');

/// Where the release of [version] goes in the storage at [place], for the
/// code in [codeFile]: the storage's bucket and region (empty when
/// [place] is no such storage), the app's folder, and the paths of the
/// sealed file and of the locked app file in the bucket. The code itself
/// is not among them.
Map<String, String> whereIs(
  File codeFile, {
  String app = kUpdateApp,
  String place = kUpdatePlace,
  required String version,
}) {
  final at = UpdatePlace(app, codeIn(codeFile));
  final storage = _bucket.firstMatch(place);
  return {
    'place': place,
    'bucket': storage?.group(1) ?? '',
    'region': storage?.group(2) ?? '',
    'folder': at.folder,
    'info': '${at.folder}/${at.name}',
    'file': '${at.folder}/${at.fileName(version)}',
  };
}

/// The languages the lines of what is new are written in: the app's.
final List<String> kNewsLanguages = kLanguageCodes;

/// The list the lines of what is new are taken from: the repository's,
/// or the one `--news=` names ([option]); `null` when that says "none",
/// for a version signed without lines.
File? newsFile(String? option) => switch (option) {
  null => File('../tool/whats_new.json'),
  'none' => null,
  final path => File(path),
};

/// What is new in [version], by language, as the list in [file] has it.
///
/// Checked strictly, unlike the app's reading: this is where the lines
/// are written. Every language of the app must have its lines, at most
/// [kNewsMost], each one text the app shows exactly as it stands (at
/// most [kNewsLineLength] signs, on one line). What is wrong is said.
Map<String, List<String>> newsOf(File file, String version) {
  final Object? all;
  try {
    all = jsonDecode(file.readAsStringSync());
  } on FormatException {
    throw FormatException('${file.path} is not a list of what is new');
  }
  if (all is! Map) {
    throw FormatException('${file.path} is not a list of what is new');
  }
  final entry = all[version];
  if (entry == null) {
    throw FormatException(
      'No lines of what is new for version $version in ${file.path}. '
      'Write them first (RELEASING.md).',
    );
  }
  if (entry is! Map) {
    throw FormatException(
      'What ${file.path} has for version $version is not lines by language',
    );
  }
  for (final language in entry.keys) {
    if (!kNewsLanguages.contains(language)) {
      throw FormatException(
        'Version $version: "$language" is not a language of the app '
        '(${kNewsLanguages.join(', ')})',
      );
    }
  }
  final news = <String, List<String>>{};
  for (final language in kNewsLanguages) {
    final lines = entry[language];
    if (lines is! List || lines.isEmpty) {
      throw FormatException('Version $version has no lines in "$language"');
    }
    if (lines.length > kNewsMost) {
      throw FormatException(
        'Version $version has ${lines.length} lines in "$language": '
        'at most $kNewsMost',
      );
    }
    final taken = <String>[];
    for (final (index, line) in lines.indexed) {
      final where = 'Version $version, "$language", line ${index + 1}';
      if (line is! String) throw FormatException('$where is not text');
      if (line.runes.length > kNewsLineLength) {
        throw FormatException(
          '$where has ${line.runes.length} signs: at most $kNewsLineLength',
        );
      }
      // The app shows a line as it reads it: it must read this one as
      // it is written.
      final shown = readNews({
        language: [line],
      })[language]?.single;
      if (shown != line) {
        throw FormatException(
          '$where must say something, on one line, with single spaces '
          'and no empty room around it',
        );
      }
      taken.add(line);
    }
    news[language] = taken;
  }
  return news;
}

/// The words of a command line and its options (`--name=value`).
(List<String>, Map<String, String>) splitArgs(List<String> args) {
  final words = <String>[];
  final options = <String, String>{};
  for (final arg in args) {
    if (!arg.startsWith('--')) {
      words.add(arg);
      continue;
    }
    final equals = arg.indexOf('=');
    final name = equals < 0 ? '' : arg.substring(2, equals);
    final value = equals < 0 ? '' : arg.substring(equals + 1);
    if (!kOptions.contains(name) || value.isEmpty) {
      throw FormatException('Not an option of this tool: $arg');
    }
    options[name] = value;
  }
  return (words, options);
}

/// What the release in [dist] is: its file with its size and
/// SHA-256 sums, and what is new in it ([news], by language).
Future<UpdateInfo> describe(
  Directory dist, {
  required String version,
  required int build,
  Map<String, List<String>> news = const {},
}) async {
  final files = <String, UpdateFile>{};
  for (final MapEntry(key: system, value: name) in kReleaseFiles.entries) {
    final file = File('${dist.path}/$name');
    final sum = await sha256.bind(file.openRead()).first;
    files[system] = UpdateFile(
      name: name,
      bytes: file.lengthSync(),
      sha256: '$sum',
    );
  }
  return UpdateInfo(version: version, build: build, files: files, news: news);
}

/// Writes `update.json` and its signature into [dist], signed with the
/// key in [keyFile]. Nothing is written unless the result is one the
/// apps will take: a file they can read, with the lines of what is new
/// ([news]) as they will show them, signed with the key they trust
/// ([trusted], its public half).
Future<void> publish(
  Directory dist,
  File keyFile, {
  required String version,
  required int build,
  String trusted = kUpdateKey,
  Map<String, List<String>> news = const {},
}) async {
  final seed = base64.decode(keyFile.readAsStringSync().trim());
  final info = await describe(dist, version: version, build: build, news: news);
  final bytes = info.encode();
  final read = UpdateInfo.parse(bytes);
  if (read == null) {
    throw FormatException('"$version" with the number $build is no version');
  }
  if (jsonEncode(read.news) != jsonEncode(news)) {
    throw const FormatException(
      'The apps would not show the lines of what is new as they are '
      'written. Nothing was written.',
    );
  }
  final signature = await sign(bytes, seed);
  if (!await signedBy(bytes, signature, trusted)) {
    throw StateError(
      'This key is not the one the published apps trust. '
      'Nothing was written.',
    );
  }
  File('${dist.path}/$kUpdateInfoName').writeAsBytesSync(bytes, flush: true);
  File('${dist.path}/$kUpdateSignatureName')
      .writeAsStringSync('$signature\n', flush: true);
}

Future<void> main(List<String> args) async {
  final (words, options) = splitArgs(args);
  final keyFile = options['key'] == null
      ? defaultKeyFile()
      : File(options['key']!);
  final codeFile = options['code'] == null
      ? defaultCodeFile()
      : File(options['code']!);
  final app = options['app'] ?? kUpdateApp;
  final trusted = options['trust'] ?? kUpdateKey;
  switch (words) {
    case ['code']:
      makeCodeFile(codeFile);
      stdout
        ..writeln('The update code was made. It is in ${codeFile.path}.')
        ..writeln('Send it only to the people who have the app.');
    case ['seal', ...final rest] when rest.length <= 1:
      final dist = Directory(rest.isEmpty ? '../dist' : rest.single);
      await seal(dist, codeFile, app: app, trusted: trusted);
      stdout.writeln('Made: $kSealedName and $kLockedName in ${dist.path}');
    case ['where']:
      final version = options['of'] ?? versionOf(File('pubspec.yaml')).$1;
      if (!RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$').hasMatch(version)) {
        throw FormatException('"$version" is not a version like 1.2.3');
      }
      final at = whereIs(
        codeFile,
        app: app,
        place: options['place'] ?? kUpdatePlace,
        version: version,
      );
      for (final MapEntry(:key, :value) in at.entries) {
        stdout.writeln('$key=$value');
      }
    case ['look']:
      // With the very code the app runs: what this finds, the apps find.
      final source = PrivateSource(
        place: options['place'] ?? kUpdatePlace,
        app: app,
        key: trusted,
      );
      final code = codeIn(codeFile);
      final look = await source.look(code);
      stdout.writeln('answer=${look.answer.name}');
      final info = look.info;
      final file = info?.files['android'];
      if (info == null || file == null) {
        exitCode = 1;
        return;
      }
      stdout.writeln('version=${info.version}');
      final dir = Directory.systemTemp.createTempSync('update_look');
      try {
        final got = await source.download(code, info, file, dir);
        stdout.writeln('fetched=${got == null ? 'no' : 'yes'}');
        if (got == null) exitCode = 1;
      } finally {
        dir.deleteSync(recursive: true);
      }
    case ['unseal', final file, final dir]:
      final info = await unseal(
        File(file),
        Directory(dir),
        codeFile,
        app: app,
        trusted: trusted,
      );
      stdout
        ..writeln('version=${info.version}')
        ..writeln('build=${info.build}')
        ..writeln('file=${info.files['android']?.name ?? ''}')
        ..writeln('sha256=${info.files['android']?.sha256 ?? ''}');
    case ['unlock', final file, final dir]:
      final info = await unlock(
        File(file),
        Directory(dir),
        codeFile,
        app: app,
        trusted: trusted,
      );
      stdout
        ..writeln('version=${info.version}')
        ..writeln('file=${info.files['android']?.name ?? ''}');
    case ['key']:
      final public = await makeKey(keyFile);
      stdout
        ..writeln('The key was made. Keep a copy of the file somewhere safe.')
        ..writeln(
          'Its public half, for kUpdateKey in lib/update_info.dart:',
        )
        ..writeln('  $public');
    case ['sign', ...final rest] when rest.length <= 1:
      final dist = Directory(rest.isEmpty ? '../dist' : rest.single);
      final (version, build) = options['version'] == null
          ? versionOf(File('pubspec.yaml'))
          : versionFrom(options['version']!);
      final list = newsFile(options['news']);
      final news = list == null
          ? const <String, List<String>>{}
          : newsOf(list, version);
      await publish(
        dist,
        keyFile,
        version: version,
        build: build,
        trusted: options['trust'] ?? kUpdateKey,
        news: news,
      );
      stdout.writeln(
        'Made: $kUpdateInfoName and $kUpdateSignatureName in ${dist.path}, '
        'for version $version ($build)',
      );
      if (news.isEmpty) {
        stdout.writeln('Without lines of what is new.');
      } else {
        stdout.writeln('What is new, as the apps will show it:');
        for (final MapEntry(key: language, value: lines) in news.entries) {
          for (final line in lines) {
            stdout.writeln('  $language: $line');
          }
        }
      }
    default:
      stderr.writeln(
        'usage: dart run tool/update_file.dart key | sign [dist] '
        '[--news=FILE|none] | code | seal [dist] | where [--of=1.2.3] '
        '| unseal FILE DIR | look',
      );
      exitCode = 64;
  }
}
