# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Any Android user who wants their phone calls recorded. They have no technical background, have
never met the author, and get through the setup alone, with only the app to guide them.

They record calls for three reasons:

- **Remembering details**: addresses, instructions, numbers and names said aloud, to listen to again later.
- **Work calls**: clients, interviews, support, kept as part of the job.
- **Safety**: threats, harassment or scam calls that may need to be shown to someone.

## Product Purpose

Call Recorder records every ordinary phone call automatically, with both voices clear, on a phone
that is not rooted. It runs in the background, always shows whether the next call will be
recorded, and warns loudly when it will not.

Success is a person who installs the file, finishes the one-time setup without help, and from then
on finds every call in the list after hanging up.

## Positioning

Android gives call audio only to its own debugging tools. Call Recorder connects to them by itself,
on the phone: it carries its own ADB client, pairs with the phone's Wireless debugging once, and
starts a small recorder with those rights. So it needs no root, no computer and no second app, which
other recorders for current Android versions do need.

## Operating Context

- The app is installed from an APK file, so Android first asks to allow installing from that source
  and later blocks some permission switches until "Allow restricted settings" is used once.
- The one-time setup has six steps for the user and takes about five minutes: turn on Developer
  options, connect to Wi-Fi, turn on Wireless debugging, pair with a six-digit code, make a test call,
  stop the phone from closing the app. The recorder starts by itself in between, and transcripts and
  notes are optional offers after it; neither is counted. Most of the steps happen in the phone's own Settings, outside the app, and the pairing code is typed
  into a notification because it disappears when its screen is left.
- After the setup the user rarely opens the app. They meet it as a status notification, a REC badge
  on the call screen, one vibration when recording starts, and a "Call recorded" notification after
  hanging up. They open the app to find and play a call.
- After a restart of the phone the app reconnects and starts the recorder by itself once the phone
  is unlocked and on Wi-Fi.
- Phone makers (Honor, Huawei, Xiaomi, Samsung) close background apps; the user has to exempt the
  app once, in settings that are named differently on each brand.
- Recording a call without telling the other person is illegal in many places; the app says so.

## Capabilities and Constraints

- Android 12 or newer. Wi-Fi is needed for the setup and each time the recorder has to start.
- Records every call automatically; one switch turns recording off.
- List of recordings with name or number, direction, time and length; filters All / Incoming /
  Outgoing and starred only; search by name or number; player with 10-second skips and speed;
  star, copy number, share, delete.
- Status page: what recording depends on, each with its fix, and a test of call audio.
- Settings: vibration at the start, REC badge, "call saved" notification, separate channels,
  quality, automatic deletion of old recordings (starred ones are kept), language.
- Languages: English, Serbian (Latin script) and Russian. The app follows the phone's language,
  any other language gets English, and the user can choose one in the app.
- Recordings are plain `.m4a` files in `Recordings/CallRecorder` on the phone. There is no account
  and nothing is uploaded today. Keeping it that way is not a binding commitment.
- Some phone makers block call audio even for this method. A test call is the only way to know.
- Words the app uses and should keep using: Setup, Status, recorder, pairing, pairing code,
  "Ready to record", "Not recording", REC badge.

## Brand Commitments

- The name is "Call Recorder" and it is not translated.
- **No computer, no root.** The whole setup is done on the phone itself, with no other app to install.
- **Never fail silently.** The app always shows whether the next call will be recorded and warns
  loudly when it will not.
- **Free, shared as a file.** No Play Store and no payment; the APK is passed on as a file or a
  download link.

## Evidence on Hand

- Screenshots of version 1.1.0 in English, Serbian and Russian: `design/screenshots/`
  (`design/screenshots/README.md` lists them).
- The install guide: `README.md`. The app file: `apk/CallRecorder-1.1.0.apk`.
- Tested: recording on one phone (Honor BKQ-N49, Android 17); the first-time setup and the three
  languages on an Android 15 emulator.
- Not on hand, so not to be made up: results from users other than the author, reviews, download
  or usage numbers, a list of phone models on which recording works. The Serbian texts have not
  been read by a native speaker.

## Product Principles

1. **A stranger finishes the setup alone.** Every step says what to tap, in words the phone itself
   uses, and the app notices by itself when a step is done.
2. **The state of recording is never a guess.** Ready, recording, and not recording each look and
   sound different, in the app and outside it.
3. **The phone is enough.** Nothing in the product may require a computer, root or another app.
4. **Out of the way once it works.** After the setup the app asks for attention only when a call
   will not be, or was not, recorded.
5. **One language per person.** Screens and notifications are in the user's language, with the
   setting names written the way their phone shows them.
