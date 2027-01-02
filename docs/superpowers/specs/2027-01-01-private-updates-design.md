# Private updates: design

Date: 2027-01-01. Status: approved by the owner on 2027-01-01, with the two-source period below as his amendment.

## Why

Call Recorder is public on GitHub since 2026-12-26, and the installed apps (1.7.0, 1.7.1) learn of new versions from the repository's public releases. The owner wants the app to reach only the few people he gives it to. Nothing about it should be listed publicly, and a person who finds any one address or gets the app file alone should not be able to follow the updates, or even tell that the storage holds an app's updates.

## What was decided with the owner

- The files live in an **AWS S3 bucket**. Files are readable by exact address; the bucket cannot be listed.
- There is **one update code for everybody**, for example `K7QD-M2XP-9RTA-HV4C`. The owner sends it through a messenger. A person types it into the app once.
- The app **calculates** from the code where the small "newest version" file is. That address is fixed for as long as the code is.
- The small file is **sealed (encrypted) with a key calculated from the code**. Without the code it is meaningless bytes: no version, no file name, nothing that says "app".
- The app file of each version has **its own address, calculated from the code and the version**. Knowing the address of the small file, or of an older app file, does not give the address of a newer one.
- The app opens the small file, compares versions, and offers the update in the same question as today.
- The structure **serves several apps from the start**. Call Recorder is the first; another app (File Syncer, for one) gets the same structure with its own addresses in the same bucket, and adding it changes nothing for the apps already there.

## Goals

1. Only a person with the code gets updates. The app file alone leads nowhere.
2. One command publishes a version; installed apps with the code offer it by themselves.
3. Everything that protects an update today stays: the owner's Ed25519 signature on the version file, the size and SHA-256 check of the app file, the check that the app file is signed with the same Android key.
4. People on 1.7.0 and 1.7.1 can get to the new version without reinstalling.
5. A second app can be added to the same bucket with its own addresses, without touching the first app's files, code or installed copies.

## Not goals

- **Cutting off one person.** With one code, the only way is a new code for everyone who stays. A code per person can be added later without changing what people typed.
- **A download link for a new person.** The app file in the bucket is locked, so nothing there installs by itself. A new person gets the app file itself from the owner, with the code. (Decided by the owner on 2027-01-02, against the first draft, which kept a plain APK at an address nobody can guess: somebody who gets hold of an address must get nothing they can read.)
- **Protecting against someone who has the code.** They can calculate every address. The signature still stops them from forging an update.
- **Dropping GitHub now.** The app keeps both sources; removing the GitHub check and making the repository private is a later step on the owner's word.
- **Putting another app into the bucket now.** This work builds the structure and uses it for Call Recorder only; File Syncer's own change is a task in its project.
- **Moving to another storage without a release.** A move is an ordinary version that has the new address built in, published at the old place.

## What must not happen

- An app that has stopped getting updates with no way for the person to see why. Settings always says whether updates are on.
- A secret in the repository or in the app file: the code, the two signing keys, AWS credentials.
- A release that the installed apps are told of before its app file is downloadable.
- A notification about any of this (the owner's rule: background work is shown in the app only).
- A change in the Kotlin recording code.

## Approaches considered

| Approach | What it gives | Why not |
|---|---|---|
| **One code, calculated addresses, sealed version file, S3** | All of the above | **Picked by the owner** |
| A code per person | One person can be cut off | More script and a list of people to keep; not needed for several people |
| Private GitHub repository, access tokens as the code | Least to build | A token is about 90 signs, made by hand; handing out tokens is a grey area |
| Dropbox | No new account | Dropbox assigns its own links, so nothing can be calculated; it may refuse a file it flags |
| Cloudflare R2 | Same as S3, no charge for downloads | The owner chose S3; R2 takes the same upload commands if he ever moves |

## How it works

### The code

- 16 signs from 32 that cannot be confused (no I, L, O, U), shown in four groups of four. Made once by the release tool with a secure random source. About 80 bits: it cannot be guessed, online or from a leaked address.
- Typing is forgiving: small letters, spaces and dashes are accepted; `O` is read as `0`, `I` and `L` as `1`.
- On the Mac it lies in `~/.config/call-recorder/update-code`, readable by its owner alone, beside the update-signing key. It is never in the repository and no tool prints it unless asked to.

### What is calculated from it

Every app has a fixed name of its own that is built into it (`call-recorder` here). Five values are calculated, each by a one-way function with its own label, so that none can be calculated from another. The app's name goes into every one of them:

| Value | From | Used for |
|---|---|---|
| **A**, 32 hex signs | the app's name and the code | the app's folder in the bucket |
| **N**, 32 hex signs | the app's name and the code | the name of the sealed version file |
| **K**, 32 bytes | the app's name and the code | the key that opens it |
| **V**, 32 hex signs | the app's name, the code and the version ("1.8.0") | the name of that version's locked app file |
| **L**, 32 bytes | the app's name, the code and the version | the key that unlocks that file |

Two apps therefore never share an address or a key, even when the owner gives both the same code. Whether they get the same code or different ones is the owner's choice per app: each app keeps its own code file.

The app and the release tool use the same Dart code for this, as they already do for signing (`app/lib/update_info.dart`, `app/tool/update_file.dart`). That code knows nothing about Call Recorder: the app's name, the bucket's address and the public key are the three things an app gives it, so another app takes the same files as they are.

### What is in the bucket

```
https://<bucket>.s3.<region>.amazonaws.com/<A>/<N>                        sealed version file
https://<bucket>.s3.<region>.amazonaws.com/<A>/<V of 1.8.0>               locked app file of 1.8.0
https://<bucket>.s3.<region>.amazonaws.com/<A>/<V of 1.8.1>               locked app file of 1.8.1

https://<bucket>.s3.<region>.amazonaws.com/<A of another app>/…           the same, for the next app
```

The bucket's address is built into the app (`kUpdateFrom`); A, N, K, V and L are not. Neither file has an extension, and both are served as plain bytes that say nothing without the code, not even what kind of file they are.

The locked app file is 16 bytes that are other every time, then the app file in pieces of 64 KiB, each sealed by itself (ChaCha20-Poly1305, with a key made from L and those 16 bytes) and followed by its 16-byte sum; the last piece says that it is the last, so that a file cut short does not pass. The app unlocks it as it comes and installs it only when what comes out has the size and the SHA-256 that the signed version file names: the owner's signature decides, as before. From outside, every app's folder is one more name that says nothing; nobody can tell how many apps there are or which files belong together.

An app's release script reads, writes and deletes only inside that app's own folder A. That is what lets the apps grow side by side: cleaning up old versions or changing the code of one app cannot touch another's files.

### The sealed version file

Inside is what is published today: the bytes of `update.json` (version, build, the app file's name, size and SHA-256, the lines of what is new) and their Ed25519 signature. Both are sealed together with K by an authenticated cipher, with a fresh random nonce on every upload. The app opens the file with K, then checks the signature with the built-in public key exactly as now, then reads it. A file that does not open, or whose signature does not fit, is treated as no answer.

The signature stays necessary: everybody with the code has K, so K alone proves nothing about who wrote the file.

### In the app

- **Two sources for a period (the owner's decision).** The first version with this feature keeps the GitHub check exactly as it is and adds the bucket beside it. With a code the app asks both and offers the newer version; when both name the same version it takes the bucket's. It downloads from the source that named the version. Without a code it asks GitHub only, as today.
- **Without a code, in that period,** nothing is lost: Settings says "Update code: not entered. Updates will soon need it". In the later version that drops GitHub, the app without a code asks the internet for nothing about updates and Settings says "Updates are off: enter the update code".
- **Entering the code:** a row in Settings, in the part about updates, opens a small dialog with one field. On "Save" the app asks the storage at once:
  - the file is there and opens: the code is kept, Settings says updates are on, and a newer version is offered if there is one;
  - the storage answers but there is no such file, or it does not open: "This code does not fit". The code is not kept; an earlier working code stays;
  - no answer from the internet: "No connection, try again". The code is not kept.
- **A reminder on the list of calls:** one quiet line, "Enter the update code to keep getting updates", until a code is entered or the person closes it. Once closed it does not come back; the Settings row stays. It covers both a new person and someone who arrives from 1.7.1. (The designer's call, not the owner's.)
- **With a code** everything is as today: the app asks when it opens, at most every two hours, shows the same question with what is new, downloads, checks size and SHA-256, and hands the file to Android. The app file is fetched from `<A>/<V of the offered version>/<name from the version file>`.
- The code is kept with the other settings of the app. The same row lets a person replace it.
- **A saved code that stops working** (the storage answers that there is no such file) is told apart from no internet: Settings then says "This code no longer works. Ask for the new one". In the two-source period the app keeps asking GitHub. (The designer's call after the builder check.)
- All new texts exist in English, Russian and Serbian (`app/tool/texts.py`).

### Publishing

`tool/release.sh` without a flag builds and checks as today, and also makes the sealed file and the locked app file in `dist/` (`update.sealed`, `update.locked`).

`tool/release.sh --publish`, after the same checks as today (nothing uncommitted, `main` is what is on GitHub):

1. checks that both files open with the code there is, uploads the locked app file to `<A>/<V>`, downloads it back over the public address and compares the SHA-256;
2. only then uploads the sealed version file to `<A>/<N>`, and asks the storage with the app's own code: the version is found, and its file is fetched and unlocks to what was signed;
3. deletes, inside `<A>/` only, the app files of versions older than the one before this one;
4. makes the GitHub release, for as long as that way is kept (the git tag is set before step 1: the release needs it);
5. says where the app file is on the Mac, for the owner to send to a new person together with the code.

`tool/release.sh --new-code` makes a new code (the old one is kept in a file beside it), fetches the current version, unlocks it with the old code, locks it anew for the new one, puts it into the new folder A and deletes the old folder A with everything in it. The new code becomes the code on the Mac only when everything is at its new addresses. The owner then sends it to the people who stay; they replace it in Settings. An app with the old code says in Settings that its code no longer works.

### The bucket, once

One bucket for all the owner's apps, with a name that says nothing about any app or the owner (`au-b0ccf2bbd923c0f51692` in `eu-north-1`, made by the first publish; the owner only gives credentials as the AWS profile `app-updates`); reading one object by address allowed to everybody, listing allowed to nobody; credentials for the release scripts that can make the bucket and set its policy once, and after that write, list, copy and delete in it. A billing alarm at a couple of dollars is the owner's to set in the AWS account; no script sets it. Downloads past 100 GB a month cost money on AWS, which is about 2,800 downloads of the app.

### Getting there from 1.7.1

The owner's order: everything is built now and reaches people through the usual GitHub way; both structures are supported for a period; GitHub is dropped only after that.

1. **Now:** the next version (1.8.0; it also carries the two text changes waiting in the working tree) has the code row in Settings and the bucket check, and keeps the GitHub check. `tool/release.sh --publish` publishes it **both ways**: as a GitHub release, so that 1.7.0 and 1.7.1 offer it, and to the bucket.
2. Its "what is new" says that updates will soon need a code and where to type it. The owner sends the code to everybody.
3. **During the period** every release goes both ways. People with a code are served by the bucket, people without by GitHub.
4. **Later, on the owner's word:** a version that drops the GitHub check from the app. After it has reached people, the repository is made private, the GitHub way of publishing is removed from `tool/release.sh`, and `RELEASING.md` and the README's part about getting the app are rewritten. This step is not part of the work now.
5. An app left without a code after that quietly stays on its version. Its owner needs the code. For as long as the GitHub releases are public, the same app file can be downloaded there unlocked: the locking protects only from that step on.

What was public since 2026-12-26 may have been copied; making the repository private does not undo that.

## Constraints

- The meaning of existing texts and flows stays; three languages; PRODUCT.md ("No computer, no root", "Never fail silently", "Free, shared as a file").
- No new package: `cryptography` and `crypto` are already in the app.
- `update_info.dart`, `update_source.dart` and `updater.dart` are shared with File Syncer. `Updater`, `UpdateInfo` and the signing stay as they are; what is new goes into a file of its own where that is possible, and the comments say where the two apps now differ.
- Work in `main`. No commit, no release, no change on GitHub or AWS, no install on the Honor without the owner's word.

## Checks

- Unit tests: the four values for a fixed app name and code (fixed vectors, so that the app and the tool can never drift apart), another app name with the same code giving four different values, forgiving typing, seal and open, a wrong code, a changed byte, a file signed with another key, a storage answer of 403 and 404, no check at all without a code.
- Page tests in three languages: the Settings row in its states, the dialog with its three outcomes, the reminder line.
- A whole update without publishing, as `RELEASING.md` describes today: a local server with `<A>/<N>` and `<A>/<V>`, on this project's emulator.
- One trial against the real bucket with a throwaway code before the first publish. Done on 2027-01-02 under a throwaway app name: three versions, the cleanup of the oldest, a new code, an app with the old code shut out; the bucket was left empty.

## Left to the builder

The exact one-way functions and labels; the cipher and how the sealed file is laid out; file and class names; the exact wording of the new texts; where exactly the row and the reminder sit, following the pages as they are; how old app files are found for deleting; the access policy's wording.

## For the owner to do

- Give the credentials of the AWS account the bucket goes into, `aws configure --profile app-updates`, and confirm that account once in a terminal with the `trust` command of `tool/storage.sh`. Added 2027-01-02 on the owner's word: only this one account may ever be used. The scripts take no other profile, drop the shell's `AWS_*` variables, and stop when the key is another account's; `RELEASING.md` has the details. The other AWS profiles on this Mac were not touched.
