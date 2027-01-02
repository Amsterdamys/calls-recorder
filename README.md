# Call Recorder

An Android app that records every ordinary phone call automatically, with both voices clear, on a phone that is **not rooted**.

It runs in the background, shows a status icon so you always know whether the next call will be recorded, and warns you loudly when it will not.

> **Where it was tested.** Recording was tested on one phone: Honor BKQ-N49, Android 17, MagicOS 11 (with version 1.0). The first-time setup of versions 1.1 and 1.2 and their three languages were tested on an Android 15 emulator only. On the Honor, versions 1.1 and 1.2.0 were installed over an earlier build and kept recording; version 1.2.1, the first built with unused code removed, was installed there the same way. Version 1.3.0 (the new look, backup and restore) was run through on the emulator and installed on the Honor over 1.2.1. Version 1.4.0 (transcripts and search) was run on the emulator only; on the Honor only the speed of the speech model was timed. It should work on other Android 12+ phones, but some manufacturers block call audio even for the method used here. Make a test call before you rely on it.

> **Check your local law.** In many places recording a call without the other person's consent is illegal.

## Download

[CallRecorder.apk](https://github.com/Amsterdamys/calls-recorder/releases/latest/download/CallRecorder.apk) (36 MB): the newest version. What is new is on the [releases page](https://github.com/Amsterdamys/calls-recorder/releases/latest).

This is needed once per phone. From version 1.7 on the app updates itself: when there is a new version it asks, shows what is new, and after **Update** downloads and installs it. **Settings → Check for updates** looks at any moment. From version 1.8 on there is also **Settings → Update code**: the person who gave you the app sends you a code, you type it once, and the app then gets its updates from a storage that is not public. Updates will soon arrive only that way.

No other app is needed. Version 1.0 needed Shizuku; since version 1.1 the app does that part itself.

Requirements: Android 12 or newer on a phone with a 64-bit ARM processor, and a Wi-Fi network.

The app is in English, Serbian (Latin script) and Russian. It follows the language of the phone, and any other language gets English. You can choose a language yourself in **Settings → Language**, or with the language icon at the top of the Setup page.

## Install: what goes first

The whole thing takes about five minutes and no computer is needed. You do it once per phone.

The app itself guides you through steps 2 to 6: its **Setup** page opens by itself on a new phone and shows one step at a time, with the instructions and a button that opens the right page of the phone's settings. Allow notifications when the Setup page asks for it at the top: while you are in the phone's settings, a Call Recorder notification then says what to tap next. The steps below are the same ones, for reference.

The Setup page also answers "What does this change on my phone?", and **Settings → Undo the setup** says how to take it all back.

### 1. Install Call Recorder

1. Download `CallRecorder.apk` from the link above and open it.
2. If the phone asks, allow installing apps from this source.
3. Open **Call Recorder**. The Setup page opens; later it is behind **Start the setup** on the main screen. It lists the steps below, opens the one to do now and ticks the ones that are done.
4. Tap **Allow** in the "Allow notifications first" card.

### 2. Turn on Developer options

1. On the Setup page, tap **Open About phone**.
2. Tap **Build number** seven times, until the phone says you are a developer. On some phones it is one level deeper, under "Software information"; on Xiaomi phones tap "OS version" instead.
3. Go back to Call Recorder with the Back button.

### 3. Turn on Wireless debugging

1. Connect the phone to Wi-Fi.
2. On the Setup page, tap **Open Developer options**. On most phones the list jumps to "Wireless debugging" by itself; otherwise scroll down to it, it is right below "USB debugging".
3. Turn on **Wireless debugging**. The first time on a Wi-Fi network, a pop-up asks "Allow wireless debugging on this network?". Tick **Always allow on this network** in that pop-up and tap **Allow**. If Wireless debugging was already on, there is no pop-up and nothing to do.
4. Go back to Call Recorder with the Back button.

### 4. Pair

1. On the Setup page, tap **Start pairing**. The code is typed into a notification, so notifications must be allowed.
2. Tap **Open Developer options**, then tap the words **Wireless debugging** (the text, not the switch), then **Pair device with pairing code**.
3. A six-digit code appears. Leave it on the screen.
4. Pull down the notifications. In the **Call Recorder** notification tap **Enter code**, type the six digits and send. If the keyboard shows no digits, switch it with its **123** or **?123** key.
5. The notification changes to **Recording is on**. Tap it to go back to Call Recorder.

The app now starts the recorder and gives itself the permissions it needs (file access, call log, the REC badge, no battery restrictions). The Setup page then asks for a test call (step 5 below), and after it for up to three more things: stopping this phone from closing the app, and, if you want them, transcripts and notes. The Status page shows the permissions; if one is still red, tap **Allow** under it.

If the phone shows the code but Call Recorder keeps saying "Waiting for the code screen", open Settings and Call Recorder side by side in split screen, tap **No notification? Type the code here** and type the code and the port (the number after the colon under the code).

**If a switch is greyed out and the phone says "App was denied access" or "Controlled by restricted setting":** Android blocks some permissions for apps installed from a downloaded file until you unlock them once.

1. Close the message.
2. Open **Settings → Apps → Call Recorder** (the Status page has a button for it).
3. Tap the **⋮** menu in the top-right corner, choose **Allow restricted settings**, and confirm with your PIN or fingerprint.
4. Go back to the Status page and tap **Allow** again.

### 5. Make a test call

The step "Make a test call" on the Setup page waits for it and ticks itself once a call is recorded.

1. Call any number and talk for 20 seconds.
2. Within a couple of seconds you feel **one short vibration**: recording has started and audio is arriving.
3. During the call a small **REC 0:12** badge shows on the call screen (not while the phone is locked).
4. After you hang up, a "Call recorded" notification appears and the call is listed in the app. Tap it to play, and check that **both** voices are clear.

If the other person is silent or faint in the recording, your phone blocks this method and the app will not work on it.

### 6. Stop the phone from closing the app

From here on calls are recorded. The last step on the Setup page makes that last: phone makers close background apps aggressively, and a closed app can no longer show its status icon or warn you. The step shows the instructions for your phone's maker and a button that opens the right page of the phone's settings. Do this for **Call Recorder**, then tap **I have done this**:

- **Honor / Huawei:** Settings → Apps → App launch → turn off "Manage automatically", then turn on **Auto-launch**, **Secondary launch** and **Run in background**.
- **Xiaomi:** Settings → Apps → the app → turn on **Autostart**, and set Battery saver to **No restrictions**.
- **Samsung:** Settings → Apps → the app → Battery → **Unrestricted**.
- **Other phones:** look for "Battery" in the app's settings page and choose **Unrestricted**.

### 7. Transcripts (optional)

After the steps, the Setup page has two optional offers. The first is to write down what is said in each call, so that you can read a call and find it by a word. It needs one download of a speech model (640 MB). It is free, the text is made on the phone and nothing is sent anywhere, and recording works without it. **Not now** leaves it for later: Settings → Transcripts.

### 8. Notes (optional)

The second comes after transcripts and offers short notes of each call: the topic, a summary, facts, things to do, and questions that were left open. It needs a second download, a language model (Google Gemma 4 E2B, 2.4 GB), and a phone with at least 6 GB of memory; on a smaller phone it is not offered. It is free too, runs on the phone, and nothing is sent anywhere. **Not now** leaves it for later: Settings → Notes.

If you leave the Setup page before the last steps are done, the main screen keeps a card that leads back to it, until each step is done or skipped.

### Coming from version 1.0

Install 1.2 over the old version and do steps 3 and 4. Developer options are already on. After the notification says "Recording is on" you can uninstall Shizuku.

## After the phone restarts

Android stops the recorder and switches Wireless debugging off at every restart. Call Recorder switches it back on and starts the recorder again by itself. On the emulator the recorder was back 15 seconds after the restart, with nothing tapped.

This needs two things:

- The phone has been unlocked once after the restart.
- The phone is on a Wi-Fi network where you chose "Always allow". On a new Wi-Fi network the phone asks "Allow wireless debugging on this network?" once.

Until then the app shows a red **"Calls are NOT being recorded"** warning. Once the recorder runs, it keeps running without Wi-Fi.

## Using the app

- **Main screen:** the recordings, grouped by day. Tap a recording to play it; the player has a seek bar, 10-second skips and 1× / 1.5× / 2× speed.
  - The colour of a row is the direction of the call: blue came in, sand went out, grey when the phone did not say.
  - **All / Incoming / Outgoing** above the list chooses which calls are shown. The star next to it shows starred recordings only, and the search icon finds a name, a number, words that were said in a call (for calls that have a transcript), or a topic from the notes. They work together.
  - The menu on each recording has Call, Star, Copy number, Share and Delete. **Call** opens the phone's own dialler with the number filled in; you press the call button there. The same button is at the top of the page of a call.
  - Press and hold a recording to tick several; the bar at the top then stars, shares or deletes all of them.
  - The **status icon** at the top, next to search, says whether calls are being recorded: a green shield when everything is ready, a red warning when not. Tap it for the Status page. A large panel appears on the main screen only during a call and when calls would not be recorded; its button does the thing that helps (for example **Open Wi-Fi settings**).
- **Page of a call:** the lines button on a recording opens it. The player is at the top; under it is what was said, sentence by sentence, each with its time. Tap a sentence to play from there. The round arrow transcribes the call again. The whole text can be copied. When the call has notes, they stand above the transcript, and the topic is also shown in the list.
- **Status page:** the current state at the top, then every condition recording depends on, with a fix button for each, and a "Test call audio now" button.
- **Back button:** closes the selection, then the player, then the search, and only then leaves the app.
- **Setup page:** the setup steps and what to do after them. It stays available under Settings → Setup guide.
- **Settings:**
  - Record calls on or off
  - Vibrate when recording starts
  - REC badge on the call screen
  - Confirmation notification after each saved call
  - Separate channels (you in one ear, the other person in the other; on by default, because transcripts are better that way) or mixed, in files half as large
  - Quality: Small, Standard or High (32, 64 or 96 kbit per second). The ⓘ next to these two explains what they change
  - Transcribe calls: writes down what was said in each call, on the phone itself. The first time it asks to download the speech model (640 MB, once; Wi-Fi is the sensible way). After that a transcript appears a minute or so after each call, and "Transcribe them" does the calls recorded earlier. With notes on, the row of the call shows both as one progress, "1 of 2" and "2 of 2"; when the text is ready the row says so until the page of the call has been opened. The model can be deleted again from the same place
  - Write notes of calls: topic, summary, facts, to-dos and open questions, written on the phone out of each transcript. The first time it asks to download the language model (2.4 GB, once). "Write notes" does the calls transcribed earlier
  - Back up everything: all recordings with their names, stars, transcripts and notes as one ZIP file, saved where you choose (Downloads, an SD card, a cloud folder)
  - Restore from a backup: adds the calls of such a file to this phone, for example a new one. Nothing that is already there is changed or deleted
  - Delete old recordings after 30, 90 or 365 days (starred ones are always kept). When there are such recordings already, the app says how many and asks before it deletes them
  - Language: same as the phone, English, Srpski or Русский
  - Undo the setup: how to switch Wireless debugging and Developer options off again

Recordings are ordinary `.m4a` files in **Internal storage › Recordings › CallRecorder**, named with the date, time and the contact, for example `2026-05-14 10.30.00 Anna Weber.m4a`. Transcripts are small text files in the hidden folder `.transcripts` next to them, notes in `.notes`.

## How you know it is recording

| When | What you see |
|---|---|
| Always | Status-bar icon: "Ready to record calls" or "Not recording" with the reason |
| In the app | The status icon at the top of the main screen: green shield, or red warning with a panel that says why |
| Recording stops being possible | A loud warning notification that names the cause and has a button for it, for example "Calls are NOT being recorded: no Wi-Fi" with **Open Wi-Fi settings** |
| A call starts | One short vibration once real audio is arriving. It works with the screen locked. |
| During a call | REC badge with a running timer, in the top corner of the call screen. Android hides it while the phone is locked, and the app hides it while Call Recorder itself is open. |
| During a call, no audio for 5 seconds | Three long vibrations, a beep in the earpiece, the badge turns red, and a warning notification |
| After a call | "Call recorded · 3:42" (tap it to open that call in the player) or a loud "Call was NOT recorded" |

The "not recording" warnings have not been triggered in a real call yet, because recording has worked in every test.

## Limits

- After a restart, recording is off until the phone has been unlocked once and is on Wi-Fi.
- Wireless debugging stays switched on while the phone is on Wi-Fi. Only devices you paired with the phone can use it.
- The automatic start after a restart has not been tested on a real phone yet.
- Only ordinary phone calls are recorded. WhatsApp, Telegram and other internet calls are not.
- Whether it survives days in the background on MagicOS has not been tested yet.
- Transcripts contain mistakes, most of all in names and numbers. On read speech at telephone quality the model got about 9 words in 100 wrong in English, 6 in Russian and 18 in Serbian; real calls are harder. Serbian comes out in Latin script and sometimes with Croatian spellings. English, Serbian and Russian were checked; the model knows 22 more European languages that were not.
- A transcript says who spoke only when the call was recorded with "Separate channels" on (the default since 1.5.1); each voice is then written down by itself. Without it both voices are one text in the order it was said, and words can be lost when both talk at once. Which channel is the phone's owner was checked on the Honor only; on another phone the two names could be swapped.
- Beeps and busy signals are left out, but music on hold can come out as words that nobody said.
- The speech model needs a lot of memory while it works. On a phone that is short of memory Android may close the app in the middle of a transcript; the recorder itself is a separate process and keeps recording, but the status icon is gone until the app is opened. The app notices this: it skips a call it did not survive twice and stops transcribing after three times in a row, until you switch it on again. This was not tried on a real phone yet.
- Notes can miss things or get them wrong, and they repeat the mistakes of the transcript. They do not name the caller: in tests the model guessed wrong names too often. Check anything important in the recording.
- Notes in Serbian are the weakest of the three languages: the grammar is often off, and a time can be misread.
- On Honor (MagicOS) the phone may stop transcripts and notes while its screen is off, and they go on when it is used again. Recording is not affected. Whether allowing the app under "App launch" (the last step of the setup) changes this has not been tested.
- Notes wait while the battery is at 45 °C or warmer.
- Transcribing was timed on one fast phone (a 10-minute call took about a minute). On a slower phone it takes several times longer. It never runs during a call.
- The APK is signed with a development key. Android may show a warning when installing it, and a later version must be signed with the same key to install over this one.

## Troubleshooting

| Problem | What to do |
|---|---|
| "Setup is not finished" | Tap Start the setup and do the steps on the Setup page |
| Allow does nothing for notifications | After two refusals Android stops asking. Allow then opens the app's notification settings; turn notifications on there |
| "Recorder is not running" | The panel names the cause and its button opens the fix: Wi-Fi settings, Wireless debugging, or pairing again. Otherwise the Setup page shows which step is missing and has a Start again button |
| "That code did not match" | Type the code that is on the screen now. A new code appears every time you open "Pair device with pairing code" |
| "Pairing is needed again" | Pair again (step 4). It happens when the paired devices were removed in Wireless debugging |
| The app is in the wrong language | Settings → Language. On the Setup page, the icon at the top right opens the same list |
| "Call audio is not available" | Open the Status page and tap "Test call audio now"; if it keeps failing, the phone blocks call audio |
| The list is empty but calls were recorded | Grant File access on the Status page |
| Recordings show "Unknown number" | Grant Call log on the Status page; names appear a few seconds after the call |
| No REC badge during calls | Grant "Display over other apps" and check the badge setting. The badge never shows while the phone is locked; rely on the vibration there. |
| A permission switch is greyed out | Allow restricted settings (see step 4) |
| The status icon disappears | Remove battery restrictions and allow auto-launch (step 6 above; the last step on the Setup page) |

## How it works

Android gives the real call audio only to system apps. The debugging shell (ADB) is also allowed to read it. Call Recorder contains its own ADB client: it pairs with the phone's Wireless debugging once, and after that it can start a program with shell rights whenever it needs to. No root and no second app.

- **Connection** (`Link.kt`, `Adb.kt`, `Mdns.kt`): pairs with Wireless debugging, finds its port, connects, and runs one short script. The script stops an older helper, gives the app its permissions, and starts the recording helper. Then the connection is closed. After a restart the app turns Wireless debugging on by itself and does the same again.
- **Recording helper** (`app/android/app/src/main/kotlin/local/recorder/callrec/helper/`): a small process that runs as the shell user, separate from the app. It watches for calls by itself, opens the call audio stream, encodes it to AAC and writes it to disk continuously, so a crash loses seconds and not the call. When the call ends it turns the stream into an `.m4a` file. Because it is a separate process, it keeps recording even if Android kills the app.
  The helper also gives the vibration signals and wakes the app when a call starts, because some phones freeze background apps.
- **App and helper** (`Wire.kt`): they talk over a port on the phone's own loopback address. Every request carries a token that only the two of them know. The app's "Internet" permission is used for this, for Wireless debugging on the same phone, and for the downloads you ask for: the speech model for transcripts and the language model for notes. The app also asks GitHub for the newest version, and with an update code the storage of the updates, at most every two hours while it is being used; that can be turned off in Settings. Recordings, transcripts and notes are never sent anywhere.
- **Guard service** (`GuardService.kt`): a foreground service in the app. It keeps the helper running, runs a self-check every ten minutes, shows the status icon and the in-call badge, and raises the warnings.
- **Transcripts** (`Speech.kt`, `Transcripts.kt`): the speech model is NVIDIA Parakeet TDT 0.6b v3, run with the sherpa-onnx library that is built into the app. The model's four files are downloaded from one fixed revision on Hugging Face and each is checked against its SHA-256. A recording is decoded, quiet voices are brought up, a small voice detector (bundled) finds where somebody speaks, stretches that are a plain tone are dropped, and each of the others is turned into sentences with their times. Two voices in separate channels are done one by one; a long stretch that gives suspiciously few words is cut at a quiet moment and tried again. One call at a time, in the background, never during a call.
- **Notes** (`Notes.kt`, `NotesModel.kt`, `NotesService.kt`): the language model is Google Gemma 4 E2B, run with Google's LiteRT-LM library that is built into the app, on the graphics processor when the phone has one the library can use. The model is told the language of the call and answers in a fixed JSON form; a long call is read in parts. It works in a process of its own (`:notes`), so when the phone runs out of memory Android can end that process and the app stays. Never during a call and never together with the speech model.
- **Updates** (`app/lib/update*.dart`, `Update.kt`): the same mechanism as in File Syncer. A release on GitHub carries a small file that names the version, the size and the SHA-256 of the APK, and an Ed25519 signature of that file. The app believes it only when the signature fits the public key built into the app, installs only a higher build number, and hands the APK to Android only when size and sum fit. An update waits for a call, a transcript, notes, a model download or a backup. With an update code the app asks a second place as well (`update_place.dart`, `update_private.dart`): a storage whose files are read by exact address and cannot be listed. From the app's name and the code it calculates where the file about the newest version is and the key that opens it; that file is the same signed file, sealed, and is believed only with the same signature. The app file of each version lies there locked, under a name calculated from the code and the version; the app unlocks it with the code as it downloads it. The app offers the newer of what the two places name. How to publish: [RELEASING.md](RELEASING.md).
- **App screens** (`app/lib/`): Flutter. The recordings list and player, the page of a call, the Setup page, the Status page and Settings.
- **Languages**: the texts of the screens are in one table, `app/tool/texts.py`, which writes `app/lib/l10n/app_*.arb` (run `python3 tool/texts.py` in `app/` after a change). The texts of notifications and errors are Android resources in `app/android/app/src/main/res/values*/strings.xml`. `lang.dart` and `Lang.kt` choose the language by the same rule. Tests check that every text exists in all three languages and that every page fits on a narrow screen in each of them.

## Build from source

Needs Flutter 3.47 or newer, a JDK, and the Android SDK.

```
cd app
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

The release build removes unused code (R8). What must not be removed is listed in `app/android/app/proguard-rules.pro`: the recording helper is started by class name and looks unused to the shrinker. After changing that file, pair and record a call again before sharing the APK.

Tests of the parts that do not need a phone:

```
cd app
flutter test
cd android
./gradlew :app:testDebugUnitTest
```

## What it is built with

- [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) with ONNX Runtime runs the speech model (Apache 2.0 and MIT). Its Android library is in `app/android/app/libs/`.
- [Silero VAD](https://github.com/snakers4/silero-vad) finds where somebody speaks (MIT). It is bundled as `silero_vad.onnx`.
- NVIDIA Parakeet TDT 0.6b v3 is the speech model (CC BY 4.0). It is not in the app or in this repository; the app downloads it when you turn transcripts on.
- [LiteRT-LM](https://github.com/google-ai-edge/LiteRT-LM) runs the language model (Apache 2.0).
- Google Gemma 4 E2B is the language model (Apache 2.0). The app downloads it when you turn notes on.
- The typeface is Onest (SIL Open Font License, `app/assets/fonts/OFL.txt`).

## Repository layout

```
app/                 Flutter project
  lib/               screens (Dart)
  lib/l10n/          texts of the screens in English, Russian and Serbian
  tool/texts.py      the table those texts are written from
  tool/screenshots.py  takes the screenshots in design/screenshots on an emulator
  android/app/src/main/
    kotlin/.../      guard service, ADB connection, recordings index, backup, transcripts, notes
    libs/            the speech library (sherpa-onnx), arm64 only
    kotlin/.../helper/   the recording helper that runs with shell rights
    res/values/colors.xml   the colours of notifications, the REC badge and the launch screen
tool/                makes and publishes a release; what is new in each version
design/              screenshots of every screen in three languages, and before/after pairs
```
