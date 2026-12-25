# Screenshots

Every main screen, dialog and notification of Call Recorder, taken from the real app
(the APK in `apk/`) on an Android 15 emulator, once per language:

- `en/` English
- `sr/` Serbian
- `ru/` Russian

The file names are the same in the three folders. The emulator itself is switched to the
language, so Android's own parts (notification shade, call screen, pairing dialog) are in
that language too. The recordings in the list are samples with made-up names and numbers.
The day headings ("Today", "Yesterday") depend on the hour of the run: before the afternoon the
samples are dated a day earlier, so one language's set can start with "Yesterday".

| Files | What they show |
|---|---|
| `01` | The list on first launch, before the setup (on a new phone the Setup page opens over it by itself) |
| `02`–`05` | Setup, steps 1 to 4. `02` also has the "Allow notifications first" card |
| `06` | Language list |
| `07` | Android asking to allow notifications |
| `08`–`10` | Setup step 4 while pairing: waiting, the notification that says what to tap in the phone's settings, typing the code in the app |
| `11`–`13` | Android's pairing code, then the app's notification open and the code typed |
| `14` | "Recording is on" notification after pairing |
| `15`–`16` | Setup after the test call: step 7 (stop the phone from closing the app) and step 8 (transcripts, optional) |
| `17` | The step's instruction as a notification over the phone's own settings |
| `18` | Setup step 6, waiting for the test call |
| `19` | The reminder on the main screen while a step is left, and the Setup page when everything is done |
| `20`–`29` | The list: full, a recording's menu, number copied, delete dialog, player, incoming only, starred only, search, nothing found, several recordings ticked |
| `30`–`32` | Status page: top, the audio test passed, permissions opened |
| `33`–`37` | Settings: top, bottom, "Delete old recordings" list, "Undo the setup", the Transcripts and Storage sections |
| `40`–`44` | A call: recording notification, REC badge on the call screen, the list during the call, the list after it, "Call recorded" notification |
| `45`–`46` | The page of a call: its notes, then what was said; and the search finding a word said in a call |
| `47` | The list before the first recording |
| `50`–`52` | Not recording (Wi-Fi off and the recorder stopped): the list, the Status page, the warning notification |
| `53` | The list with recording switched off in Settings |
| `60`–`61` | Large text (1.3): the list and Settings |
| `62`–`63` | The phone on its side: the list and the page of a call |

These are version 1.5.3, the "Two tones" look described in `../../DESIGN.md`. A name ending in
`-dark` is the same screen in the dark theme. `../compare/` puts
screens of two versions side by side.

The notes and the transcript in `45` and `46` are a sample written for the screenshots, in the language of the
run: the speech model is not downloaded during a run, so `37` shows it as not downloaded.

Not here: the download of the speech model and a call being transcribed, states that last a second or two ("Pairing…", "Starting the recorder…"), the warnings
during a call that is not being recorded, and "Pairing is needed again".

## Taking them again

```
cd app
python3 -I tool/screenshots.py en
python3 -I tool/screenshots.py sr
python3 -I tool/screenshots.py ru
```

One run takes about ten minutes. It needs the emulator `emulator-5554` (a rootable one: the
system language is changed with `adb root`) and `ffmpeg`. It reinstalls the app from
`apk/CallRecorder-<version>.apk`, goes through the first-time setup, and replaces the contents of
`Recordings/CallRecorder` on the emulator with the samples. Do not point it at a real phone.

A phase can be run alone, for example `python3 -I tool/screenshots.py en screens calls`; the
phases are `prepare`, `first_run`, `pairing`, `screens`, `calls` and `problem`, and each needs
the state the one before it leaves.
