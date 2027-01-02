# Private Updates Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Installed apps with an update code learn of new versions from a private S3 bucket, beside the GitHub check that stays for a period; one command publishes both ways.

**Architecture:** Pure Dart code calculates four values (folder A, file name N, key K, version folder V) from an app name and the code, and seals the signed `update.json` with K. The app asks the bucket when a code is entered and GitHub as before, and offers the newer answer. The release tool seals with the same Dart code; a shell script uploads with the `aws` CLI.

**Tech Stack:** Dart/Flutter, `package:crypto` (HMAC-SHA256), `package:cryptography` (ChaCha20-Poly1305, Ed25519), Kotlin `SharedPreferences`, bash, `aws` CLI v2.

**Spec:** `docs/superpowers/specs/2027-01-01-private-updates-design.md`

## Global Constraints

- No new package. No change in the Kotlin recording code (`Prefs.kt` is settings and may get lines).
- Every new text in `en`, `ru`, `sr` through `app/tool/texts.py`, then `python3 -I tool/texts.py` and `flutter gen-l10n`.
- No notification. No commit, push, release, install on a real phone or AWS call without the owner's word.
- The code, the signing keys and AWS credentials are never in the repository and are not printed by any tool.
- `updater.dart`, `update_info.dart` stay as they are; `update_source.dart` gets one optional parameter.
- The app name is `call-recorder`. The bucket is `au-b0ccf2bbd923c0f51692` in `eu-north-1`; the place is `https://au-b0ccf2bbd923c0f51692.s3.eu-north-1.amazonaws.com/`. The AWS profile is `app-updates` (`CR_AWS_PROFILE` names another).
- A code is 16 signs of `0123456789ABCDEFGHJKMNPQRSTVWXYZ`.

## Decisions taken after the builder check

- A saved code whose file is gone (the storage answers 403 or 404) is told apart from no internet. Settings then says "This code no longer works. Ask for the new one". The app keeps asking GitHub.
- The bucket's address and the scheme are public on GitHub during the two-source period: the owner chose the GitHub way for this period.
- `Prefs.kt` gets the two keys `updateCode` and `updateCodeHintClosed`.

## Review Focus

- A code pasted from a messenger with spaces, dashes, small letters, a line break, or `O`/`I`/`L`: read as the same code.
- The bucket answers 403 for a file that is not there (no listing allowed): that is "no such file", not an error.
- The bucket and GitHub name the same version: the bucket's copy is downloaded; the other source is not asked for the file.
- The bucket is unreachable but GitHub answers: the GitHub version is still offered.
- A publish that stops half way: the apps are never told of a version whose app file is not downloadable; running it again finishes.

---

### Task 1: Code, calculated values and sealing

**Files:** Create `app/lib/update_place.dart`; Test `app/test/update_place_test.dart`.

**Produces:**
- `const String kUpdatePlace` (`CR_UPDATE_PLACE`), `const String kUpdateApp = 'call-recorder'`, `const String kCodeSigns`.
- `String? readCode(Object? typed)`: the 16 signs, or `null`.
- `String showCode(String code)`: `K7QD-M2XP-9RTA-HV4C`.
- `String makeCode([Random? random])`.
- `class UpdatePlace { UpdatePlace(String app, String code); String folder; String name; List<int> key; String versionFolder(String version); Uri infoAddress(String place); Uri fileAddress(String place, String version, String fileName); }`. Each value is HMAC-SHA256 with the code as key over `app-updates/1/<label>/<app>[/<version>]`, labels `folder`, `name`, `key`, `version`; A, N and V are the first 16 bytes in hex.
- `Future<List<int>> sealInfo(List<int> info, String signature, List<int> key, {Random? random})` and `Future<(List<int>, String)?> openInfo(List<int> sealed, List<int> key)`. Layout: one byte `1`, 12 bytes nonce, ciphertext, 16 bytes MAC; inside: 64 bytes signature, then the bytes of `update.json`.

- [x] Tests first: fixed vectors for one app and code; another app with the same code gives four other values; forgiving reading; a made code reads back; seal then open; wrong key, a changed byte, a short file give `null`. Run, see them fail.
- [x] Implement, run, pass.

### Task 2: The bucket as a source

**Files:** Create `app/lib/update_private.dart`; Modify `app/lib/update_source.dart` (`download` gets `Uri? at`); Test `app/test/update_private_test.dart`.

**Produces:**
- `enum PlaceAnswer { found, noFile, noAnswer }`, `class PlaceLook { PlaceAnswer answer; UpdateInfo? info; }`.
- `class PrivateSource { PrivateSource({place, app, key, timeout, idle}); Future<PlaceLook> look(String code); Future<File?> download(String code, UpdateInfo info, UpdateFile file, Directory dir, {progress, stopped}); }`. 403, 404, a file that does not open or is not signed: `noFile`. Another status, no connection, a timeout: `noAnswer`.
- `class UpdateSources { UpdateSources({UpdateSource? public, PrivateSource? private, required String? Function() code}); Future<UpdateInfo?> latest(); Future<File?> download(UpdateInfo, UpdateFile, Directory, {progress, stopped}); PlaceAnswer? lastAnswer; Future<PlaceLook> tryCode(String code); bool get hasPlace; }`. `latest` asks both at once and gives the one with the higher build; on a tie the bucket's.

- [x] Tests first against a local `HttpServer`, as `update_source_test.dart` does, including the Review Focus lines 2 to 4. Fail, implement, pass.

### Task 3: Settings row, dialog, reminder, texts

**Files:** Modify `app/lib/update.dart`, `app/lib/main.dart`, `app/lib/home.dart`, `app/tool/texts.py`, `app/android/app/src/main/kotlin/local/recorder/callrec/Prefs.kt`, `app/lib/api.dart` if `Health` needs a getter; Test `app/test/update_test.dart`, `app/test/pages_test.dart`.

- `makeUpdater(model, {UpdateSources? sources, Directory? downloads})`; `UpdateScope` also carries the sources.
- `UpdateRows` gets a third row "Update code" with three states: not entered, entered, no longer works. It is there only when a place is built in.
- `UpdateCodeDialog`: one field, **Cancel** and **Save**; outcomes: wrong shape, does not fit, no connection, accepted (saved to `updateCode`, then `updater.checkNow()`).
- `UpdateCodeReminder` on the list of calls: shown when a place is built in, no code is saved, `updateCodeHintClosed` is not set and the setup reminder is not shown. **Enter** opens the dialog; the close button sets `updateCodeHintClosed`.
- `updateAutoD` no longer names GitHub alone.

- [x] Tests first in three languages: the row's states, the dialog's outcomes, the reminder shown, closed and gone. Fail, implement, pass. `flutter analyze` clean.

### Task 4: The release tool

**Files:** Modify `app/tool/update_file.dart`; Test `app/test/update_file_tool_test.dart`.

Commands beside `key` and `sign`, all taking `--code=FILE`, `--app=NAME`, `--place=URL`:
- `code`: makes `~/.config/call-recorder/update-code` (mode 600), never over one that is there, and does not print it. (A new code is made by `tool/storage.sh recode` into `update-code.next` and becomes the code only when everything is at its new addresses.)
- `seal [dist]`: writes `dist/update.sealed` from `update.json` and `update.json.sig`, and opens it again before it is kept.
- `where [--of=1.8.0]`: prints `place=`, `folder=`, `name=`, `version=`, `link=` lines (version from the pubspec unless `--of`).
- `unseal FILE DIR`: writes `update.json` and `update.json.sig` into DIR when FILE opens with the code and is signed with the trusted key; prints the version and the app file's name.
- `look`: asks the storage with the app's own `PrivateSource` and fetches the app file; `tool/storage.sh` runs it after every upload.

- [x] Tests first, fail, implement, pass.

### Task 5: Publishing to the bucket

**Files:** Create `tool/storage.sh`; Modify `tool/release.sh`; Create `tool/test_release.sh` (a try-out with a stand-in `aws` and a local server).

- `tool/storage.sh ensure|put|copy|list|remove|check`: reads bucket and region from the place; `ensure` says plainly when there are no credentials, when the name belongs to somebody else, or when the account forbids public reading; creates the bucket with reading by address for everybody and no listing when it is not there.
- `tool/release.sh --publish`: checks credentials and bucket first; builds, signs, seals; tags; uploads the app file and reads it back over the public address with its SHA-256; then the sealed file, read back and opened; deletes older app files inside A; makes the GitHub release; prints the link. Every step can be run again.
- `tool/release.sh --new-code`: as the spec describes.

- [x] Write the try-out script, run it against the stand-in, see each step and a second run pass.

### Task 6: Version, what is new, documents

**Files:** `app/pubspec.yaml`, `app/lib/version.dart` (1.8.0+21), `tool/whats_new.json`, `RELEASING.md`, `README.md`.

- [x] All tests, `flutter analyze`, a release build.
- [ ] The whole update on this project's emulator against a local server laid out as the bucket is. Not done on 2027-01-01: no emulator was running and it could not be told which of the AVDs is this project's.
- [ ] The first publish against the real bucket, once the owner has given the credentials.

## After the plan (2027-01-02)

Three things changed on the owner's word after the tasks above were done; the design and `RELEASING.md` describe the state that resulted, and where this plan says otherwise they are right.

- The bucket is in `eu-north-1`, and the owner made it in the AWS console.
- Only one AWS account is ever used: a fixed profile, an account the owner confirms once in a terminal, and a hook for Claude Code.
- The app file in the bucket is locked with the code and has a calculated name without an extension (`lockFile`, `unlockFile` in `app/lib/update_place.dart`; `update.locked` in `dist/`). There is no download link for a new person any more.

- [x] One trial against the real bucket under a throwaway app name and code: three versions, the cleanup of the oldest, a new code, an app with the old code shut out. The bucket was left empty.
