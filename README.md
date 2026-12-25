# Call Recorder

An Android app that records every ordinary phone call automatically, with both voices clear, on a phone that is **not rooted**.

It runs in the background, shows a status icon so you always know whether the next call will be recorded, and warns you loudly when it will not.

> **Where it was tested.** Recording was tested on one phone: Honor BKQ-N49, Android 17, MagicOS 11 (with version 1.0). The first-time setup of versions 1.1 and 1.2 and their three languages were tested on an Android 15 emulator only. On the Honor, versions 1.1 and 1.2.0 were installed over an earlier build and kept recording; version 1.2.1, the first built with unused code removed, has not been on a real phone yet. It should work on other Android 12+ phones, but some manufacturers block call audio even for the method used here. Make a test call before you rely on it.

> **Check your local law.** In many places recording a call without the other person's consent is illegal.

## Download

[apk/CallRecorder-1.2.1.apk](apk/CallRecorder-1.2.1.apk) (23 MB) — open the link and press "Download raw file".

No other app is needed. Version 1.0 needed Shizuku; since version 1.1 the app does that part itself.

Requirements: Android 12 or newer on a phone with a 64-bit ARM processor, and a Wi-Fi network.

The app is in English, Serbian (Latin script) and Russian. It follows the language of the phone, and any other language gets English. You can choose a language yourself in **Settings → Language**, or with the language icon at the top of the Setup page.

## Install: what goes first

The whole thing takes about five minutes and no computer is needed. You do it once per phone.

The app itself guides you through steps 2 to 6: its **Setup** page opens by itself on a new phone and shows one step at a time, with the instructions and a button that opens the right page of the phone's settings. Allow notifications when the Setup page asks for it at the top: while you are in the phone's settings, a Call Recorder notification then says what to tap next. The steps below are the same ones, for reference.

The Setup page also answers "What does this change on my phone?", and **Settings → Undo the setup** says how to take it all back.

### 1. Install Call Recorder

1. Download `CallRecorder-1.2.1.apk` from the link above and open it.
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
4. Pull down the notifications. In the **Call Recorder** notification tap **Enter code**, type the six digits and send. If the keyboard shows letters, the digits are behind its **?123** key.
5. The notification changes to **Recording is on**. Tap it to go back to Call Recorder.

The app now starts the recorder and gives itself the permissions it needs (file access, call log, the REC badge, no battery restrictions). The Setup page then asks for the last step, a test call (step 6 below), and after it shows how to stop this phone from closing the app. The Status page shows the permissions; if one is still red, tap **Allow** under it.

If the phone shows the code but Call Recorder keeps saying "Waiting for the code screen", open Settings and Call Recorder side by side in split screen, tap **Type the code here instead** and type the code and the port (the number after the colon under the code).

**If a switch is greyed out and the phone says "App was denied access" or "Controlled by restricted setting":** Android blocks some permissions for apps installed from a downloaded file until you unlock them once.

1. Close the message.
2. Open **Settings → Apps → Call Recorder** (the Status page has a button for it).
3. Tap the **⋮** menu in the top-right corner, choose **Allow restricted settings**, and confirm with your PIN or fingerprint.
4. Go back to the Status page and tap **Allow** again.

### 5. Stop the phone from killing the app

Phone makers close background apps aggressively. After the setup the app shows the instructions for your phone's maker under "One thing left", until you tap **I have done this**. Do this for **Call Recorder**:

- **Honor / Huawei:** Settings → Apps → App launch → turn off "Manage automatically", then turn on **Auto-launch**, **Secondary launch** and **Run in background**.
- **Xiaomi:** Settings → Apps → the app → turn on **Autostart**, and set Battery saver to **No restrictions**.
- **Samsung:** Settings → Apps → the app → Battery → **Unrestricted**.
- **Other phones:** look for "Battery" in the app's settings page and choose **Unrestricted**.

### 6. Make a test call

This is the last step on the Setup page, which waits for it and ticks it by itself once a call is recorded.

1. Call any number and talk for 20 seconds.
2. Within a couple of seconds you feel **one short vibration**: recording has started and audio is arriving.
3. During the call a small **REC 0:12** badge shows on the call screen (not while the phone is locked).
4. After you hang up, a "Call recorded" notification appears and the call is listed in the app. Tap it to play, and check that **both** voices are clear.

If the other person is silent or faint in the recording, your phone blocks this method and the app will not work on it.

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
  - **All / Incoming / Outgoing** above the list chooses which calls are shown. The star next to it shows starred recordings only, and the search icon finds a name or number. They work together.
  - The menu on each recording has Star, Copy number, Share and Delete.
  - Press and hold a recording to tick several; the bar at the top then stars, shares or deletes all of them.
  - The **status icon** at the top, next to search, says whether calls are being recorded: a green shield when everything is ready, a red warning when not. Tap it for the Status page. A large panel appears on the main screen only during a call and when calls would not be recorded; its button does the thing that helps (for example **Open Wi-Fi settings**).
- **Status page:** the current state at the top, then every condition recording depends on, with a fix button for each, and a "Test call audio now" button.
- **Setup page:** the setup steps and what to do after them. It stays available under Settings → Setup guide.
- **Settings:**
  - Record calls on or off
  - Vibrate when recording starts
  - REC badge on the call screen
  - Confirmation notification after each saved call
  - Separate channels (you in one ear, the other person in the other) or mixed
  - Quality: Small, Standard or High
  - Delete old recordings after 30, 90 or 365 days (starred ones are always kept)
  - Language: same as the phone, English, Srpski or Русский
  - Undo the setup: how to switch Wireless debugging and Developer options off again

Recordings are ordinary `.m4a` files in **Internal storage › Recordings › CallRecorder**, named with the date, time and the contact, for example `2026-05-14 10.30.00 Anna Weber.m4a`.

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
| The status icon disappears | Remove battery restrictions and allow auto-launch (step 5) |

## How it works

Android gives the real call audio only to system apps. The debugging shell (ADB) is also allowed to read it. Call Recorder contains its own ADB client: it pairs with the phone's Wireless debugging once, and after that it can start a program with shell rights whenever it needs to. No root and no second app.

- **Connection** (`Link.kt`, `Adb.kt`, `Mdns.kt`): pairs with Wireless debugging, finds its port, connects, and runs one short script. The script stops an older helper, gives the app its permissions, and starts the recording helper. Then the connection is closed. After a restart the app turns Wireless debugging on by itself and does the same again.
- **Recording helper** (`app/android/app/src/main/kotlin/local/recorder/callrec/helper/`): a small process that runs as the shell user, separate from the app. It watches for calls by itself, opens the call audio stream, encodes it to AAC and writes it to disk continuously, so a crash loses seconds and not the call. When the call ends it turns the stream into an `.m4a` file. Because it is a separate process, it keeps recording even if Android kills the app.
  The helper also gives the vibration signals and wakes the app when a call starts, because some phones freeze background apps.
- **App and helper** (`Wire.kt`): they talk over a port on the phone's own loopback address. Every request carries a token that only the two of them know. The app's "Internet" permission is used for this and for Wireless debugging on the same phone, and for nothing else.
- **Guard service** (`GuardService.kt`): a foreground service in the app. It keeps the helper running, runs a self-check every ten minutes, shows the status icon and the in-call badge, and raises the warnings.
- **App screens** (`app/lib/`): Flutter. The recordings list and player, the Setup page, the Status page and Settings.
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

## Repository layout

```
apk/                 ready-to-install APK
app/                 Flutter project
  lib/               screens (Dart)
  lib/l10n/          texts of the screens in English, Russian and Serbian
  tool/texts.py      the table those texts are written from
  tool/screenshots.py  takes the screenshots in design/screenshots on an emulator
  android/app/src/main/
    kotlin/.../      guard service, ADB connection, recordings index
    kotlin/.../helper/   the recording helper that runs with shell rights
    res/values/colors.xml   the colours of notifications, the REC badge and the launch screen
design/              screenshots of every screen in three languages, and before/after pairs
```
