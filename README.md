# Call Recorder

An Android app that records every ordinary phone call automatically, with both voices clear, on a phone that is **not rooted**.

It runs in the background, shows a status icon so you always know whether the next call will be recorded, and warns you loudly when it will not.

> **Tested on one phone only:** Honor BKQ-N49, Android 17, MagicOS 11. It should work on other Android 12+ phones, but some manufacturers block call audio even for the method used here. Make a test call before you rely on it.

> **Check your local law.** In many places recording a call without the other person's consent is illegal.

## Download

| What | Where |
|---|---|
| **Call Recorder** (this app) | [apk/CallRecorder-1.0.1.apk](apk/CallRecorder-1.0.1.apk) — open the link and press "Download raw file" |
| **Shizuku** (required helper, free and open source) | [Google Play](https://play.google.com/store/apps/details?id=moe.shizuku.privileged.api) or [GitHub release v13.6.0](https://github.com/RikkaApps/Shizuku/releases/tag/v13.6.0) |

Requirements: Android 12 or newer, and a Wi-Fi network for the setup.

## Install: what goes first

Do the steps in this order. The whole thing takes about ten minutes and no computer is needed.

### 1. Turn on Developer options

1. Open **Settings → About phone**.
2. Tap **Build number** seven times, until the phone says you are a developer.
3. Open **Settings → System → Developer options** and turn on **USB debugging**.

### 2. Install and start Shizuku

Shizuku is what gives the recorder access to call audio. Without it the app cannot record.

1. Install **Shizuku** from Google Play or from the GitHub link above.
2. Open Shizuku and allow its notifications.
3. Connect the phone to Wi-Fi.
4. In Shizuku, under **Start via Wireless debugging**, tap **Pairing**.
5. Go to **Developer options → Wireless debugging** (tap the text, not only the switch), turn it on, and tap **Pair device with pairing code**.
6. A six-digit code appears. Pull down the notification shade and type that code into the Shizuku notification.
7. Go back to Shizuku and tap **Start**. It should now say **Shizuku is running**.

### 3. Install Call Recorder

1. Download `CallRecorder-1.0.1.apk` from the link above and open it.
2. If the phone asks, allow installing apps from this source.
3. Open **Call Recorder**. A Shizuku prompt appears: choose **Allow all the time**.

### 4. Grant the app's permissions

In Call Recorder, tap the status card at the top to open the **Status** page, then tap **Allow** on every line that is not green:

| Permission | What it is for |
|---|---|
| Notifications | The status icon and the "not recording" warnings |
| File access | Listing and playing the recordings |
| Call log | Showing who each call was with |
| Display over other apps | The REC badge on the call screen |
| No battery restrictions | Keeping the status and warnings alive in the background |

**If a switch is greyed out and the phone says "App was denied access" or "Controlled by restricted setting":** Android blocks some permissions for apps installed from a downloaded file until you unlock them once.

1. Close the message.
2. Open **Settings → Apps → Call Recorder**.
3. Tap the **⋮** menu in the top-right corner, choose **Allow restricted settings**, and confirm with your PIN or fingerprint.
4. Go back to the Status page and tap **Allow** again.

The menu item only appears after you have seen the "denied" message once.

### 5. Stop the phone from killing the apps

Phone makers close background apps aggressively. Do this for **both Shizuku and Call Recorder**:

- **Honor / Huawei:** Settings → Apps → App launch → turn off "Manage automatically", then turn on **Auto-launch**, **Secondary launch** and **Run in background**.
- **Xiaomi:** Settings → Apps → the app → turn on **Autostart**, and set Battery saver to **No restrictions**.
- **Samsung:** Settings → Apps → the app → Battery → **Unrestricted**.
- **Other phones:** look for "Battery" in the app's settings page and choose **Unrestricted**.

### 6. Make a test call

1. The main screen should say **Ready to record**.
2. Call any number and talk for 20 seconds.
3. Within a couple of seconds you feel **one short vibration**: recording has started and audio is arriving.
4. During the call a small **REC 0:12** badge shows on the call screen (not while the phone is locked).
5. After you hang up, a "Call recorded" notification appears and the call is listed in the app. Tap it to play, and check that **both** voices are clear.

If the other person is silent or faint in the recording, your phone blocks this method and the app will not work on it.

## After the phone restarts

Shizuku stops every time the phone restarts, and recording is off until it runs again. The app shows a red **"Calls are NOT being recorded"** warning within a minute when this happens.

To bring it back:

1. Connect to Wi-Fi.
2. Open **Shizuku** and tap **Start**. If it cannot connect, turn **Wireless debugging** on again in Developer options and tap Start once more.
3. Call Recorder returns to **Ready to record** by itself within a few seconds.

Shizuku can also start by itself after a restart when the phone is on Wi-Fi. That needs one command from a computer with `adb`:

```
adb shell pm grant moe.shizuku.privileged.api android.permission.WRITE_SECURE_SETTINGS
```

This automatic start has not been tested yet on the test phone, so check the status icon after every restart.

## Using the app

- **Main screen:** the status card, then all recordings grouped by day. Tap a recording to play it; the player has a seek bar, 10-second skips and 1× / 1.5× / 2× speed. The menu on each recording has Star, Share and Delete. Search by name or number, or filter to starred recordings.
- **Status page:** every condition recording depends on, with a fix button for each, and a "Test call audio now" button.
- **Settings:**
  - Record calls on or off
  - Vibrate when recording starts
  - REC badge on the call screen
  - Confirmation notification after each saved call
  - Separate channels (you in one ear, the other person in the other) or mixed
  - Quality: Small, Standard or High
  - Delete old recordings after 30, 90 or 365 days (starred ones are always kept)

Recordings are ordinary `.m4a` files in **Internal storage › Recordings › CallRecorder**, named with the date, time and the contact, for example `2026-05-14 10.30.00 Anna Weber.m4a`.

## How you know it is recording

| When | What you see |
|---|---|
| Always | Status-bar icon: "Ready to record calls" or "NOT ARMED" with the reason |
| Recording stops being possible | A loud warning notification |
| A call starts | One short vibration once real audio is arriving. It works with the screen locked. |
| During a call | REC badge with a running timer. Android hides it while the phone is locked. |
| During a call, no audio for 5 seconds | Three long vibrations, a beep in the earpiece, the badge turns red, and a warning notification |
| After a call | "Call recorded · 3:42" or a loud "Call was NOT recorded" |

The "not recording" warnings have not been triggered in a real call yet, because recording has worked in every test.

## Limits

- Recording is off after a restart until Shizuku is started again, and Shizuku needs Wi-Fi to start.
- Nothing runs until the phone has been unlocked once after a restart.
- Only ordinary phone calls are recorded. WhatsApp, Telegram and other internet calls are not.
- Whether it survives days in the background on MagicOS has not been tested yet.
- The APK is signed with a development key. Android may show a warning when installing it, and a later version must be signed with the same key to install over this one.

## Troubleshooting

| Problem | What to do |
|---|---|
| "Shizuku is not running" | Open Shizuku and tap Start (Wi-Fi and Wireless debugging must be on) |
| "Shizuku access not granted" | Tap Allow on the status card, or open Shizuku → Authorized apps and enable Call Recorder |
| "Call audio is not available" | Open the Status page and tap "Test call audio now"; if it keeps failing, the phone blocks call audio |
| The list is empty but calls were recorded | Grant File access on the Status page |
| Recordings show "Unknown number" | Grant Call log on the Status page; names appear a few seconds after the call |
| No REC badge during calls | Grant "Display over other apps" and check the badge setting. The badge never shows while the phone is locked; rely on the vibration there. |
| A permission switch is greyed out | Allow restricted settings (see step 4) |
| The status icon disappears | Remove battery restrictions and allow auto-launch (step 5) |

## How it works

Android gives the real call audio only to system apps. The debugging shell (ADB) is also allowed to read it, and Shizuku lets an app run code with those shell rights without root.

- **Recording helper** (`app/android/app/src/main/kotlin/local/recorder/callrec/helper/`): a small process started through Shizuku that runs as the shell user, separate from the app. It watches for calls by itself, opens the call audio stream, encodes it to AAC and writes it to disk continuously, so a crash loses seconds and not the call. When the call ends it turns the stream into an `.m4a` file. Because it is a separate process, it keeps recording even if Android kills the app.
  The helper also gives the vibration signals and wakes the app when a call starts, because some phones freeze background apps.
- **Guard service** (`GuardService.kt`): a foreground service in the app. It keeps the helper connected, runs a self-check every ten minutes, shows the status icon and the in-call badge, and raises the warnings.
- **App screens** (`app/lib/`): Flutter. The recordings list and player, the Status page and Settings.

## Build from source

Needs Flutter 3.47 or newer, a JDK, and the Android SDK.

```
cd app
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Optional: grant everything from a computer instead of tapping through the Status page.

```
adb shell pm grant local.recorder.callrec android.permission.POST_NOTIFICATIONS
adb shell pm grant local.recorder.callrec android.permission.READ_CALL_LOG
adb shell appops set local.recorder.callrec MANAGE_EXTERNAL_STORAGE allow
adb shell appops set local.recorder.callrec SYSTEM_ALERT_WINDOW allow
adb shell cmd deviceidle whitelist +local.recorder.callrec
adb shell cmd deviceidle whitelist +moe.shizuku.privileged.api
```

## Repository layout

```
apk/                 ready-to-install APK
app/                 Flutter project
  lib/               screens (Dart)
  android/app/src/main/
    aidl/            interface between the app and the recording helper
    kotlin/.../      guard service, helper connection, recordings index
    kotlin/.../helper/   the recording helper that runs with shell rights
```
