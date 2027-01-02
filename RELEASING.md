# Publishing a version

A version is published **two ways** for as long as both are kept:

- **To the storage**, for the apps with the update code: an S3 bucket in which the app has a folder with a calculated name. It holds a sealed file that names the newest version, and one locked app file per version. Both are bytes that say nothing without the code, under names that say nothing.
- **As a GitHub release**, for the apps without a code: `CallRecorder.apk`, `update.json` and `update.json.sig`. This is File Syncer's mechanism; its `docs/releasing.md` and `docs/lessons.md` have the longer story.

An app asks both and offers the newer version. The design is in `docs/superpowers/specs/2027-01-01-private-updates-design.md`.

**The repository must stay public** for the GitHub way (it is since 2026-12-26): for a private repository GitHub answers "not found". Dropping that way is a later step: a version whose app no longer asks GitHub, and only after it has reached people, a private repository.

## Once: the credentials, and the one AWS account

Only one AWS account is ever used: the owner's own, through the AWS profile `app-updates`. The other profiles on this computer are for the owner's work and are never touched. Three things hold that:

- `tool/storage.sh` names the profile `app-updates` in every call. No setting and no variable names another, and the shell's `AWS_*` variables are dropped before anything runs.
- Before any call to the storage the script asks AWS which account the key belongs to, and stops unless it is the account the owner confirmed (`~/.config/call-recorder/aws-account`). It also stops when the key of `app-updates` is written a second time in `~/.aws/credentials`: then it is another profile's key.
- In Claude Code, a hook of this project (`.claude/settings.json`, `.claude/hooks/only-own-aws-account.py`) refuses every `aws` command that does not carry `--profile app-updates`, and keeps Claude from confirming the account.

The key is made once in the AWS console of that account: IAM, Users, Create user (`app-updates`, no console access), "Attach policies directly", "Create policy" with the JSON below; then the user's "Security credentials", "Create access key", "Command Line Interface (CLI)".

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:ListBucket", "s3:GetBucketPolicy", "s3:PutBucketPolicy", "s3:PutBucketPublicAccessBlock"],
      "Resource": "arn:aws:s3:::au-b0ccf2bbd923c0f51692"
    },
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
      "Resource": "arn:aws:s3:::au-b0ccf2bbd923c0f51692/*"
    }
  ]
}
```

Such a key can do nothing outside this bucket. Then, in a terminal:

```
aws configure --profile app-updates     # the key, its secret, eu-north-1, and Enter for the format
tool/storage.sh trust                   # asks for the account's 12-digit number; saves it when the key is that account's
```

`trust` works only when a person types in a terminal.

The first `tool/release.sh --publish` makes the update code. The bucket was made by the owner in the AWS console with the form's defaults (the script also makes it when it is not there, with a key that may create buckets). The bucket is `au-b0ccf2bbd923c0f51692` in `eu-north-1`; its address is `kUpdatePlace` in `app/lib/update_place.dart` and is built into the app, so it must not change after the first release. The script lets anybody read a file by its exact address and nobody list the bucket.

An account that forbids public reading ("Block Public Access" for the whole account, or an organisation's rule) cannot hold the bucket: the script stops and says so.

## Steps

1. Set the version in `app/pubspec.yaml` (`version: 1.8.0+21`) and the same two values in `app/lib/version.dart`. The number after the `+` must grow with every release.
2. Write what is new into `tool/whats_new.json` under that version: at most five lines of at most 120 signs in each of `en`, `ru` and `sr`. The apps show them in their question. A test fails while they are missing or the versions differ.
3. Run the tests, commit, and push to `main`.
4. `tool/release.sh` builds the files in `dist/` and checks them. Try that APK on a phone: a published version reaches everybody by itself.
5. `tool/release.sh --publish` does the same again and publishes both ways. It uploads the locked app file, reads it back over its public address, and only then uploads the sealed file that tells the apps; then it asks the storage the way an app with the code does. Within about two hours of use every installed app offers the version.

A publish that stopped half way is finished by running step 5 again. A draft or a pre-release on GitHub is not "latest": no app is told of it.

## The update code

- It is in `~/.config/call-recorder/update-code`, for example `K7QD-M2XP-9RTA-HV4C`. Read it there and send it through a messenger, only to the people who have the app. They type it once in **Settings → Update code**.
- A new person gets two things from you: the app file itself, `dist/CallRecorder.apk`, and the code. There is no download link: what is in the storage is locked, and only an installed app with the code can use it.
- **To cut somebody off:** `tool/release.sh --new-code` makes a new code, locks what is published anew for it at its new addresses, and deletes the old ones. The code before is kept in `update-code.old`. Send the new code to the people who stay. An app with the old code says in Settings that its code no longer works.
- One code serves everybody. It cannot cut off one person without a new code for all the others.

## Several apps in one bucket

Nothing in `app/lib/update_place.dart` and `tool/storage.sh` is about Call Recorder. An app gives its name (`kUpdateApp`, here `call-recorder`), the bucket's address and its public key; the name goes into every calculated value, so two apps share no address and no key even with the same code. Each app's script reads, writes and deletes only in its own folder.

## What must never be lost

None of these is in git. Keep a copy of each somewhere safe.

- **The key that signs the app:** this Mac's `~/.android/debug.keystore`. Android updates an installed app only with a file signed by the same key. `tool/release.sh` refuses any other. If it is lost, everybody has to uninstall the app and set the phone up again.
- **The key that signs updates:** `~/.config/call-recorder/update-signing.key`. Its public half is `kUpdateKey` in `app/lib/update_info.dart`. If it is lost, the installed apps can never be told of a later version. Whoever has it and can also change the published files can make every app install what they like, so it is never printed, copied into the repository or sent anywhere.
- **The update code:** `~/.config/call-recorder/update-code`. If it is lost, nobody can publish to where the apps look; everybody then needs a new code. It is never in the repository and no script prints it.

## Trying it without publishing

**The storage script, without AWS:** `tool/try_storage.sh` runs `tool/storage.sh` against a stand-in for the `aws` command and a local server, with a throwaway key and code: first publish, a second run, later versions, a publish that stops half way, a new code, missing credentials, an account that forbids public reading. It says PASS or FAIL for each step. It does not prove how AWS itself answers.

**A whole update on the emulator:** `flutter build apk` takes `--dart-define=CR_UPDATE_FROM=http://10.0.2.2:8899/releases/`, `CR_UPDATE_PLACE=http://10.0.2.2:8899/bucket/`, `CR_UPDATE_KEY=<public half of a throwaway key>`, `CR_VERSION` and `CR_BUILD`. In `app/`:

- `dart run tool/update_file.dart key --key=<file>` makes the throwaway key and `dart run tool/update_file.dart code --code=<file>` a throwaway code;
- `dart run tool/update_file.dart sign <folder with CallRecorder.apk> --key=<file> --trust=<public half> --version=1.8.1+22 --news=<list>` signs, and `dart run tool/update_file.dart seal <folder> --code=<file> --trust=<public half>` seals;
- `dart run tool/update_file.dart where --code=<file> --of=1.8.1 --place=http://10.0.2.2:8899/bucket/` prints the two paths (`info=`, `file=`) to put `update.sealed` and `update.locked` at (`seal` makes both).

Serve the folder with `python3 -m http.server 8899`; the emulator reaches the Mac as `10.0.2.2`. For the GitHub way serve `releases/latest/download/update.json`, `update.json.sig` and `releases/download/v1.8.1/CallRecorder.apk` as well. The GitHub way was done so on 2026-12-26: found, fetched, installed without a question from Android, and open again after eight seconds.
