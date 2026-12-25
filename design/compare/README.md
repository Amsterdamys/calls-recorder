# Before and after

The same screen in version 1.1.0 (left) and 1.2.0 (right), in English, from the Android 15
emulator. Version 1.2.0 is the build with the fixes for the design critique of 24 December 2026
(`.impeccable/critique/`). Both halves are kept only here: `../screenshots/` holds the newest version.

| File | Screen | What changed |
|---|---|---|
| `1-first-launch.png` | The list on first launch | A neutral "Set up recording" card and icon instead of a red error; the status bar is readable and the app fills the screen |
| `2-setup-step-1.png` | Setup, step 1 | Notifications are asked for first, so the instructions can follow the user into the phone's settings; the intro says the method may be blocked and offers "What does this change on my phone?"; six steps, with the test call as the last; waiting steps are readable |
| `3-setup-finished.png` | Setup when done | "Recording is on" at the top, one thing left to do with an "I have done this" button, the steps folded below |
| `4-not-recording.png` | The list when calls are not recorded | The button says what it does ("Open Wi-Fi settings") instead of "Fix" |
| `5-warning-notification.png` | The warning notification | The cause is in the title, the notification has a button for the fix, "NOT ARMED" is "Not recording", "Call recorded" is a row of its own that opens the call |
| `6-during-a-call.png` | The list during a call | The REC badge no longer covers the app's own title bar |

## 1.5.2 and 1.5.3

The same screen in version 1.5.2 (left) and 1.5.3 (right), from the design pass of 25 December 2026. Most are from the
Android 15 emulator; `01`, `07`, `09`, `14` and `16` are drawn from the source, because those states are hard to catch.
The samples are dated by the day of the run, so the day headings differ.

| File | Screen | Findings | What changed |
|---|---|---|---|
| `1.5.3/01-recordings.png` | The list, 360 dp wide | F4, F5, A14 | Numbers are whole, the star stands beside the name, the three filters have one size, times follow the phone |
| `1.5.3/02-nothing-found.png` | Search without a result | F17, F18 | A way back to the whole list, a button that clears the words |
| `1.5.3/03-delete.png` | Deleting a recording | F9 | Says that it is final |
| `1.5.3/04-setup-first-screen.png` | Setup, step 1 | F13, F15 | What the setup gives comes first; one main button |
| `1.5.3/05-setup-code.png` | Setup, typing the code in the app | F16, F34 | “Hide” stands above its fields; “Pair” waits for the code |
| `1.5.3/06-setup-step-7.png` | Setup, step 7 | F14, F30 | “Skip this step” is underlined; buttons stand 8 dp apart |
| `1.5.3/07-transcribing-ru.png` | The list during transcription, Russian | F3 | The percentage is not cut off any more |
| `1.5.3/08-page-of-a-call.png` | The page of a call | F24, F25, F26 | Back is an arrow to the left, the number is shown, the copy button stands beside “Transcript” |
| `1.5.3/09-no-transcript.png` | A call without a transcript | F2 | Says that there is none yet |
| `1.5.3/10-status-not-recording.png` | Status, not recording | F21, F33 | One repair button; the grey button says why it is grey |
| `1.5.3/11-permissions.png` | Status, permissions opened | F22 | Can be closed again |
| `1.5.3/12-warning-notification.png` | The warning notification | F20, F31 | Stands by itself, with its button; red |
| `1.5.3/13-call-recorded-notification.png` | “Call recorded” | F31 | In the green of the app |
| `1.5.3/14-during-a-call-ru.png` | During a call, Russian | F23 | No loose dot at the end of the line |
| `1.5.3/15-settings.png` | Settings, storage | F28 | The full stop at the end of the line |
| `1.5.3/16-separate-channels.png` | Settings, audio | F27 | The last switch stands in line with the others |
| `1.5.3/17-phone-on-its-side.png` | The phone on its side (before above, after below) | A10, A11 | No black band beside the camera; the top bar in line with the list |
| `1.5.3/18-call-on-its-side.png` | The page of a call on its side (before above, after below) | N1 | The buttons in line with the content |
| `1.5.3/19-empty-list.png` | Before the first recording | addition | Two voices, in the colours of incoming and outgoing calls |
