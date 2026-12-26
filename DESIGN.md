---
name: Call Recorder
description: Two tones. Colour says which way a call went and whether calls are being recorded, and nothing else.
colors:
  ground: "#FAFAF9"
  card: "#FFFFFF"
  ink: "#17181B"
  ink-soft: "#56575A"
  hairline: "#DEDEDC"
  incoming-tint: "#E1EAF7"
  incoming: "#2456A6"
  outgoing-tint: "#F8E8D7"
  outgoing: "#A3541A"
  unknown-tint: "#ECECEA"
  unknown: "#5B5C60"
  recording-ok: "#0B7A4B"
  not-recording: "#C2182B"
  on-strong: "#FFFFFF"
  dark-ground: "#0E0F11"
  dark-card: "#1A1B1E"
  dark-ink: "#EDEEF0"
  dark-ink-soft: "#AFB0B3"
  dark-incoming-tint: "#16263B"
  dark-incoming: "#8FB6F5"
  dark-outgoing-tint: "#3A2816"
  dark-outgoing: "#F2B47C"
  dark-unknown-tint: "#1D1E21"
  dark-unknown: "#A9AAAE"
  dark-recording-ok: "#3DD68C"
  dark-not-recording: "#FF6B7A"
  dark-on-strong: "#0E0F11"
typography:
  headline:
    fontFamily: "Onest"
    fontSize: "26px"
    fontWeight: 700
    lineHeight: 1.12
    letterSpacing: "-0.3px"
  title-page:
    fontFamily: "Onest"
    fontSize: "22px"
    fontWeight: 700
    letterSpacing: "-0.2px"
  title-row:
    fontFamily: "Onest"
    fontSize: "16.5px"
    fontWeight: 600
    lineHeight: 1.25
  heading-section:
    fontFamily: "Onest"
    fontSize: "13px"
    fontWeight: 700
    lineHeight: 1.3
  body:
    fontFamily: "Onest"
    fontSize: "14.5px"
    fontWeight: 400
    lineHeight: 1.4
  note:
    fontFamily: "Onest"
    fontSize: "13.5px"
    fontWeight: 400
    lineHeight: 1.4
  label:
    fontFamily: "Onest"
    fontSize: "14.5px"
    fontWeight: 600
rounded:
  button: "14px"
  row: "16px"
  card: "18px"
  panel: "22px"
  chip: "999px"
spacing:
  row-gap: "6px"
  page-side: "12px"
  card-inside: "16px"
components:
  recording-row-incoming:
    backgroundColor: "{colors.incoming-tint}"
    textColor: "{colors.ink}"
    rounded: "{rounded.row}"
  recording-row-outgoing:
    backgroundColor: "{colors.outgoing-tint}"
    textColor: "{colors.ink}"
    rounded: "{rounded.row}"
  player-incoming:
    backgroundColor: "{colors.incoming}"
    textColor: "{colors.on-strong}"
    rounded: "{rounded.panel}"
  player-outgoing:
    backgroundColor: "{colors.outgoing}"
    textColor: "{colors.on-strong}"
    rounded: "{rounded.panel}"
  status-panel-ready:
    backgroundColor: "{colors.recording-ok}"
    textColor: "{colors.on-strong}"
    rounded: "{rounded.panel}"
  status-panel-not-recording:
    backgroundColor: "{colors.not-recording}"
    textColor: "{colors.on-strong}"
    rounded: "{rounded.panel}"
  chip:
    backgroundColor: "{colors.card}"
    textColor: "{colors.ink}"
    rounded: "{rounded.chip}"
    height: "40px"
  chip-selected:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.ground}"
  button-primary:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.ground}"
    rounded: "{rounded.button}"
    height: "48px"
---

# Design System: Call Recorder

The source of every value here is `app/lib/look.dart`. The Android side (notifications, the REC
badge, the launch screen) repeats four of them in `app/android/app/src/main/res/values/colors.xml`.

## Overview

**Creative North Star: "Two tones"**

A call has a direction, and the recorder has a state. Those are the two things a person looks for
in this app, so they are the two things that get colour. A call that came in is cool blue, a call
that was made is warm sand, and one whose direction is not known is grey. Recording that works is
green and recording that does not is red. Everything else is ink on a near-white ground, or the
same the other way round in the dark.

The app is used by people with no technical background, some of them in a tense moment. It should
read at a glance and look calm. It must not look like a spy tool, and no style may cost legibility.

**Key Characteristics:**

- Colour carries meaning or it is absent. No decorative accent colour.
- One typeface, Onest, in four weights. It has the Latin and Cyrillic letters of English, Serbian and Russian.
- Flat: no shadows. Layers are told apart by tone.
- Every state is told by shape and words as well as by colour.

## Colors

A neutral ground with two tones for direction and two for state.

### Direction

- **Incoming blue** (#2456A6 on #E1EAF7; dark #8FB6F5 on #16263B): rows, marks, stars and the player of calls that came in.
- **Outgoing sand** (#A3541A on #F8E8D7; dark #F2B47C on #3A2816): the same for calls that were made.
- **Unknown grey** (#5B5C60 on #ECECEA; dark #A9AAAE on #1D1E21): calls the call log gave no direction for.

### State

- **Recording green** (#0B7A4B; dark #3DD68C): the "Ready to record" panel, ticks in the checklists, a switch that is on, notifications while recording works (grey when it is off or not set up).
- **Not-recording red** (#C2182B; dark #FF6B7A): the "Not recording" panel, a failed check and the button that repairs it, error text.

### Neutral

- **Ink** (#17181B; dark #EDEEF0): text, the selected chip, primary buttons.
- **Soft ink** (#56575A; dark #AFB0B3): notes and section headings on neutral surfaces.
- **Ground** (#FAFAF9; dark #0E0F11) and **Card** (#FFFFFF; dark #1A1B1E).

### Named Rules

**The Two Jobs Rule.** A colour on screen answers "which way did this call go?" or "are calls
being recorded?". If it answers neither, it is ink or ground.

**The Thinned Ink Rule.** Second-line text on a tinted row is the ink at 74 % opacity, never a grey.

**The Inside-Out Rule.** On a coloured panel, the mark and the button swap the panel's two
colours: a disc or button in the text colour, its sign or label in the panel colour.

## Typography

**Font:** Onest, bundled in `app/assets/fonts` (SIL Open Font License). A plain, slightly rounded
sans with clear numerals. Times and durations use tabular figures.

### Hierarchy

- **Headline** (700, 26, line 1.12): the headline of the panel that leads a page.
- **Page title** (700, 22): the top bar, and the name in the player.
- **Row title** (600, 16.5): names in the list, titles of checks, steps and settings.
- **Section heading** (700, 13, soft ink): "Today", "Recording", "Storage".
- **Body** (400, 14.5, line 1.4): instructions and details in panels.
- **Note** (400, 13.5, line 1.4): second lines and footers. Nothing that carries an instruction is smaller.
- **Label** (600, 14.5): buttons and chips.

## Layout

One column. Page sides are 12 dp; cards hold their content 16 dp in. Rows of the list are 6 dp
apart. Content is at most 640 dp wide and centred on a tablet. Touch targets are at least 48 dp,
also where the drawn shape is smaller (a chip is 40 dp high to the eye).

## Elevation & Depth

Flat. No shadows anywhere. A card is one step lighter than the ground, the player and the status
panel are solid colour.

## Shapes

Corners grow with the size of the thing: buttons 14, rows 16, cards 18, panels 22, chips fully
round. The row being played has a 2.5 dp outline in its own tone; a ticked row has the same in ink.
The setup step to do now is the one card with an outline. Only steps that need the user carry a number ("Step 2 of 6"); the one the phone does by itself and the optional ones carry an icon and say so. No one-sided bars.

## Components

- **Recording row:** a rounded row in the tint of its direction, a 38 dp round mark in the strong tone with an arrow (in or out) or a handset, name, then time, length and number.
- **Direction chips:** All, Incoming, Outgoing. The two directions carry the dot of their tone, so the chips are the key to the list.
- **Player:** a block in the strong tone of the call it plays, text and controls in the on-strong colour.
- **Status panel:** green, red or neutral. A 44 dp round mark, a headline, one sentence, at most one button.
- **Progress of a call:** one line of words and a 4 dp bar in the strong tone. When notes follow the transcript the bar has two halves and the words begin with "1 of 2" or "2 of 2"; the first half stays full during the second step.
- **Ready mark:** in the place of that progress, a filled tick and "Transcript and notes ready" in the strong tone, and a dot on the lines button. Both go when the page of the call has been opened, or after a day.
- **Check mark of a row:** a filled green disc with a tick, a red ring with an exclamation mark, or a dashed grey ring for "not checked yet".
- **Group card:** rows of one topic on one card, no dividers.
- **Page of a call:** the player in the strong tone of the call fills the top, with the phone's clock and battery drawn in the colour that shows on it. Below it each sentence of the transcript is a card with its time in the strong tone; the sentence being played has a 2 dp outline in that tone. The list keeps that sentence in view for somebody who is reading along, and never moves for somebody who scrolled away, reads the notes, or uses a screen reader; they get one ink button at the bottom that leads back. Call, star, share and delete stand in the top row.
- **Notes of a call:** one block in the light tint of the call, above the transcript: the topic as its title, a summary, then facts, to-dos and open questions, each with its own small icon in the strong tone. The last line always says that a model wrote it. In the list the topic is the third line of a row.
- **Empty list:** before the first recording, two voices as bars in blue and sand; after a filter or a search that found nothing, a grey icon, the reason and "Show all".
- **Found line:** under a row that the search found by what was said: the time in the strong tone, then the sentence with the searched words on a filled mark of that tone. At most three per call.
- **Launcher icon:** five rounded bars, the sound of two voices, in two greens (#0E7C66, #35C29B) on a mint ground (#D3F4E6), with the coral-red dot of a recording (#FF5A5F). It is the one place with its own colours: light and cheerful on a home screen, and nothing like the icons of the phone's maker.
- **Buttons:** primary is ink, 48 dp high. Red only for the repair of a failed check. A plain choice is underlined text (`QuietLink`), in line with the text over it. A page has one filled button at a time.

## Motion

Only where something changes, and brief: 150 ms for a filter, 240 ms for the player that comes up and for a row that changes height, 220 ms for a star that is given. The empty list draws its two voices once, in 800 ms. Everything decelerates, nothing bounces, nothing repeats except the dot of a recording in progress. With "Remove animations" on in the phone's settings nothing moves (`app/lib/motion.dart`).

## Do's and Don'ts

### Do:

- **Do** take every colour and text style from `look.dart`. Screens set no font sizes of their own.
- **Do** give every state a shape or a word besides its colour.
- **Do** keep the contrast test in `app/test/pages_test.dart` passing when a colour changes.
- **Do** check new text in Serbian and Russian at 320 dp and at text scale 1.3.

### Don't:

- **Don't** add an accent colour, a gradient or a shadow.
- **Don't** use blue or sand for anything but the direction of a call.
- **Don't** use green or red for anything but the state of recording.
- **Don't** put grey text on a tinted row.
