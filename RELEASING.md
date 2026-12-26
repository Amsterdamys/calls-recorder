# Publishing a version

A version is a release on this repository's GitHub Releases page with three files: `CallRecorder.apk`, `update.json` and `update.json.sig`. The last two are how the installed apps learn of it. The mechanism is File Syncer's; its `docs/releasing.md` and `docs/lessons.md` have the longer story.

**The repository (or the one the releases are in) must be public.** The apps ask without signing in; for a private repository GitHub answers "not found" and no app ever hears of a new version. The address is `kUpdateFrom` in `app/lib/update_info.dart`.

## Steps

1. Set the version in `app/pubspec.yaml` (`version: 1.8.0+20`) and the same two values in `app/lib/version.dart`. The number after the `+` must grow with every release.
2. Write what is new into `tool/whats_new.json` under that version: at most five lines of at most 120 signs in each of `en`, `ru` and `sr`. The apps show them in their question. A test fails while they are missing or the versions differ.
3. Run the tests, commit, and push to `main`.
4. `tool/release.sh` builds the three files in `dist/` and checks them. Try that APK on a phone: a published version reaches everybody by itself.
5. `tool/release.sh --publish` does the same again, sets the tag and makes the release. Within about two hours of use every installed app offers it. In the first minutes GitHub can still answer with the version before.

A draft or a pre-release is not "latest": no app is told of it.

## What must never be lost

Neither is in git. Keep a copy of both somewhere safe.

- **The key that signs the app:** this Mac's `~/.android/debug.keystore`. Android updates an installed app only with a file signed by the same key. `tool/release.sh` refuses any other. If it is lost, everybody has to uninstall the app and set the phone up again.
- **The key that signs updates:** `~/.config/call-recorder/update-signing.key`. Its public half is `kUpdateKey` in `app/lib/update_info.dart`. If it is lost, the installed apps can never be told of a later version. Whoever has it and can also change the releases can make every app install what they like, so it is never printed, copied into the repository or sent anywhere.

## Trying an update without publishing

`flutter build apk` takes `--dart-define=CR_UPDATE_FROM=http://10.0.2.2:8899/releases/`, `CR_UPDATE_KEY=<public half of a throwaway key>`, `CR_VERSION` and `CR_BUILD`. In `app/`, `dart run tool/update_file.dart key --key=<file>` makes the throwaway key, and `dart run tool/update_file.dart sign <folder with CallRecorder.apk> --key=<file> --trust=<public half> --version=1.8.0+20 --news=<list>` signs. Serve `releases/latest/download/update.json`, `update.json.sig` and `releases/download/v1.8.0/CallRecorder.apk` with `python3 -m http.server 8899`; the emulator reaches the Mac as `10.0.2.2`. Done so on 2026-12-26: found, fetched, installed without a question from Android, and open again after eight seconds.
