// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get allow => 'Allow';

  @override
  String get close => 'Close';

  @override
  String get starting => 'Starting…';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Same as the phone';

  @override
  String get openAppSettings => 'Open the app settings';

  @override
  String get openFailed => 'Could not open this recording';

  @override
  String get deleteTitle => 'Delete recording?';

  @override
  String get deleteFinal => 'This cannot be undone.';

  @override
  String get deleteWithText =>
      'The transcript and the notes are deleted too. This cannot be undone.';

  @override
  String get deleteFailed => 'Not deleted. The phone did not allow it.';

  @override
  String copied(String number) {
    return 'Copied $number';
  }

  @override
  String get searchHint => 'Name or number';

  @override
  String get filterAll => 'All';

  @override
  String get filterIncoming => 'Incoming';

  @override
  String get filterOutgoing => 'Outgoing';

  @override
  String get showAll => 'Show all';

  @override
  String get showStarred => 'Show starred only';

  @override
  String get search => 'Search';

  @override
  String get searchClose => 'Close the search';

  @override
  String get searchClear => 'Clear';

  @override
  String get emptyIncoming => 'No incoming calls here';

  @override
  String get emptyOutgoing => 'No outgoing calls here';

  @override
  String get emptyNoMatch => 'Nothing matches';

  @override
  String get emptyNone => 'No recordings yet';

  @override
  String get emptyDirectionHint =>
      'A recording whose direction is not known is only under All.';

  @override
  String get emptyNoMatchHint => 'Try a different name or number.';

  @override
  String get emptyNoMatchHintText =>
      'Try another name, number or word from the call.';

  @override
  String get emptyStarred => 'No starred recordings';

  @override
  String get emptyStarredHint =>
      'Star a recording in its ⋮ menu and you find it here.';

  @override
  String get emptyNoAccessHint =>
      'Allow file access on the Status page so that the recordings can be shown here.';

  @override
  String get emptySetupHint =>
      'Finish the setup first. After that every call appears here.';

  @override
  String get emptyHint => 'Your calls appear here after you hang up.';

  @override
  String get unknownNumber => 'Unknown number';

  @override
  String get menuStar => 'Star';

  @override
  String get menuUnstar => 'Remove star';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get semDone => 'Done';

  @override
  String get semOk => 'In order';

  @override
  String get semProblem => 'Problem';

  @override
  String get semWaits => 'Waiting';

  @override
  String get semIncoming => 'Incoming call';

  @override
  String get semOutgoing => 'Outgoing call';

  @override
  String get semStarred => 'Starred';

  @override
  String get semSelect => 'Select';

  @override
  String get menuCall => 'Call';

  @override
  String get dialFailed => 'No phone app was found on this phone.';

  @override
  String get menuCopy => 'Copy number';

  @override
  String get menuShare => 'Share';

  @override
  String get back10 => 'Back 10 seconds';

  @override
  String get forward10 => 'Forward 10 seconds';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get tipReady => 'Ready to record';

  @override
  String get tipReadyUnfinished => 'Ready to record · permissions are missing';

  @override
  String get tipRecording => 'Recording this call';

  @override
  String get tipStarting => 'Recorder is starting';

  @override
  String get tipOff => 'Recording is off';

  @override
  String get tipProblem => 'Not recording';

  @override
  String get cardOffDetail => 'Calls are not being recorded.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get cardRecording => 'Recording';

  @override
  String get cardBothSides => 'Both sides are being captured.';

  @override
  String get cardAudioArriving => 'Audio is arriving from the call.';

  @override
  String get cardStartingTitle => 'Starting to record…';

  @override
  String get cardStartingDetail => 'Waiting for audio from the call.';

  @override
  String get cardCallNotRecorded => 'This call is NOT being recorded';

  @override
  String get cardNoAudio => 'No audio is arriving from the call.';

  @override
  String get cardReadyDetail => 'Every call is recorded automatically.';

  @override
  String get actionSetUp => 'Start the setup';

  @override
  String get actionDetails => 'See what is wrong';

  @override
  String permsLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n permissions are still missing',
      one: '1 permission is still missing',
    );
    return '$_temp0';
  }

  @override
  String get statusTitle => 'Status';

  @override
  String get testOk =>
      'Call audio is available. The next call will be recorded.';

  @override
  String testFailed(String detail) {
    return 'The test failed: $detail';
  }

  @override
  String get sectionRecording => 'Recording';

  @override
  String get itemSetup => 'One-time setup';

  @override
  String get itemSetupOk =>
      'Done. Call Recorder starts the recorder by itself.';

  @override
  String get itemSetupNo => 'Needed once, to get access to call audio.';

  @override
  String get itemRecorder => 'Recorder running';

  @override
  String get itemRecorderWaits => 'Starts as soon as the setup is done.';

  @override
  String get itemAudio => 'Call audio available';

  @override
  String get itemAudioOk => 'Checked automatically every few minutes.';

  @override
  String get itemAudioNo => 'Not checked yet.';

  @override
  String get testButton => 'Test call audio now';

  @override
  String get testWaits => 'Possible as soon as the recorder is running.';

  @override
  String get sectionPermissions => 'Permissions';

  @override
  String get permNotifications => 'Notifications';

  @override
  String get permNotificationsD =>
      'The status icon and the warning when a call is not recorded.';

  @override
  String get permFiles => 'File access';

  @override
  String get permFilesD => 'Needed to list and play the recordings.';

  @override
  String get permCallLog => 'Call log';

  @override
  String get permCallLogD => 'Shows who each call was with.';

  @override
  String get permOverlay => 'Display over other apps';

  @override
  String get permOverlayD => 'The REC badge on the call screen.';

  @override
  String get permBattery => 'No battery restrictions';

  @override
  String get permBatteryD =>
      'Keeps the status and the warnings alive in the background.';

  @override
  String get restrictedHint =>
      'If a switch is greyed out and the phone says “Controlled by Restricted Setting”: open the app settings with the button below, tap ⋮ in the top-right corner and choose “Allow restricted settings”. Then tap “Allow” here again.';

  @override
  String get statusFooter =>
      'After the phone restarts, the recorder starts again by itself as soon as the phone is unlocked and on Wi-Fi. You get a warning notification whenever calls are not being recorded.';

  @override
  String get setupGuide => 'Setup guide';

  @override
  String get setupGuideD => 'The steps of the setup and what to do after it';

  @override
  String get setupTitle => 'Setup';

  @override
  String get setupLead =>
      'One setup, about five minutes, no computer. After it every call is recorded by itself.';

  @override
  String get setupIntro =>
      'Android gives call audio only to its own debugging tools, and the setup connects Call Recorder to them. Some phone makers block this: the test call at the end shows whether it works on your phone.';

  @override
  String get setupIntroDone =>
      'After a restart of the phone Call Recorder reconnects by itself, once the phone is unlocked and on Wi-Fi.';

  @override
  String get legalNote =>
      'In many places it is illegal to record a call without telling the other person. Check the law where you live.';

  @override
  String get namesDiffer =>
      'The names of these settings can differ a little from phone to phone.';

  @override
  String stepOf(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get stepAuto => 'The phone does this by itself';

  @override
  String get stepOptional => 'Optional';

  @override
  String get s1Title => 'Turn on Developer options';

  @override
  String get s1a =>
      'Tap the button below. The “About phone” page of the phone settings opens.';

  @override
  String get s1b =>
      'Find “Build number” and tap it seven times, until the phone says “You are now a developer!”. The phone may ask for your PIN.';

  @override
  String get s1c => 'Come back to this page with the Back button.';

  @override
  String get s1Hint =>
      'On some phones “Build number” is one level deeper, under “Software information”. On Xiaomi, Redmi and POCO phones tap “OS version” (or “MIUI version”) seven times instead.';

  @override
  String get s1Button => 'Open About phone';

  @override
  String get s2Title => 'Connect to Wi-Fi';

  @override
  String get s2Text =>
      'The setup works only while the phone is on Wi-Fi. Any Wi-Fi network will do. Mobile data is not enough.';

  @override
  String get s2Button => 'Open Wi-Fi settings';

  @override
  String get s3Title => 'Turn on Wireless debugging';

  @override
  String get s3a => 'Tap the button below. “Developer options” opens.';

  @override
  String get s3b =>
      'Find “Wireless debugging” and turn its switch on. If the list does not jump to it by itself, scroll down: it is in the “Debugging” part, right below “USB debugging”.';

  @override
  String get s3c =>
      'If the phone asks “Allow wireless debugging on this network?”, tick “Always allow on this network” and then tap “Allow”.';

  @override
  String get s3Button => 'Open Developer options';

  @override
  String get s3CanToggle =>
      'It is off now. Call Recorder can turn it on by itself.';

  @override
  String get s3Unknown =>
      'This phone does not tell Call Recorder whether the switch is on. When you have turned it on, tap “It is on, continue”.';

  @override
  String get s3Confirm => 'It is on, continue';

  @override
  String get s4Title => 'Pair Call Recorder with the phone';

  @override
  String get s4Done => 'The phone trusts Call Recorder.';

  @override
  String get s4Text =>
      'The phone will show a six-digit code. You type it into a Call Recorder notification, because the code disappears when you leave its screen.';

  @override
  String get s4Button => 'Start pairing';

  @override
  String get s4a =>
      'Tap the button under this list. “Developer options” opens.';

  @override
  String get s4b =>
      'Find “Wireless debugging” again and tap these words. Tap the text, not the switch.';

  @override
  String get s4c =>
      'Tap “Pair device with pairing code”. A six-digit code appears. Stay on that screen.';

  @override
  String get s4d =>
      'Pull the notifications down from the top of the screen. In the Call Recorder notification tap “Enter code”, type the six digits and send. If the keyboard shows no digits, switch it with the “123” or “?123” key.';

  @override
  String get pairWaiting => 'Waiting for the code screen…';

  @override
  String get pairFound =>
      'The code screen is open. Type the code into the notification.';

  @override
  String get pairBusy => 'Pairing…';

  @override
  String get notifOff =>
      'Notifications are off, so the notification for the code cannot appear.';

  @override
  String get typeHere => 'No notification? Type the code here';

  @override
  String get typeHide => 'Hide';

  @override
  String get typeHereHint =>
      'The code disappears when you leave its screen, so this works only with Settings and Call Recorder side by side in split screen.';

  @override
  String get pairingCode => 'Pairing code';

  @override
  String get port => 'Port';

  @override
  String get portHelp => 'The number after the colon';

  @override
  String get pair => 'Pair';

  @override
  String get s5Title => 'The recorder starts';

  @override
  String get s5Done => 'It runs on its own, even when this app is closed.';

  @override
  String get s5Waits =>
      'It starts by itself right after pairing. There is nothing to do here.';

  @override
  String get s5Button => 'Start again';

  @override
  String get nextTitle => 'One thing left';

  @override
  String get nextTestTitle => 'Make a test call';

  @override
  String get nextTestText =>
      'Call any number and talk for about 20 seconds. One short vibration at the start means that the recording has begun. After you hang up, the call appears in the list. Play it and check that both voices are clear. If the other person is silent or very faint, this phone blocks the method and the app will not work on it.';

  @override
  String get nextKeepTitle => 'Stop the phone from closing the app';

  @override
  String get keepHonor =>
      'Honor and Huawei phones close apps that run in the background. Tap the button below: the list “App launch” opens. Find Call Recorder in it, turn off “Manage automatically”, then turn on “Auto-launch”, “Secondary launch” and “Run in background”. If another page opens, the list is in Settings → Apps → App launch.';

  @override
  String get keepXiaomi =>
      'Xiaomi phones close apps that run in the background. Tap the button below, turn on “Autostart”, then open “Battery saver” and choose “No restrictions”.';

  @override
  String get keepSamsung =>
      'Samsung phones put apps that run in the background to sleep. Tap the button below, open “Battery” and choose “Unrestricted”.';

  @override
  String get keepOther =>
      'Some phones close apps that run in the background. Tap the button below, open the battery settings of the app and choose “Unrestricted”. If the phone has an “Autostart” switch for apps, turn it on for Call Recorder.';

  @override
  String get toRecordings => 'Go to the recordings';

  @override
  String get moreSteps => 'To finish the setup';

  @override
  String get setupLater => 'Finish later';

  @override
  String get setupUnfinished => 'The setup is not finished';

  @override
  String get setupContinue => 'Continue the setup';

  @override
  String get s7Why =>
      'Without this the phone can close Call Recorder after a while. Calls are still recorded, but the status icon disappears and the app can no longer warn you when something is wrong.';

  @override
  String get openAppLaunch => 'Open “App launch”';

  @override
  String get s7Skip => 'Skip this step';

  @override
  String get stepReopen => 'Do this step now';

  @override
  String get semSkipped => 'Skipped';

  @override
  String get s7Done => 'The phone was told to leave the app running.';

  @override
  String get s7Skipped =>
      'Skipped. If the status icon ever disappears, come back to this step.';

  @override
  String get s7Waits =>
      'Keeps the phone from closing Call Recorder in the background.';

  @override
  String get s8Title => 'Transcripts of calls (optional)';

  @override
  String get s8Text =>
      'Call Recorder can write down what was said in every call. Then you can read a call, and find it by any word that was said in it.';

  @override
  String s8What(int mb) {
    return 'For this the app needs a speech model: one download of $mb MB.';
  }

  @override
  String s8Model(String name) {
    return 'Model: $name';
  }

  @override
  String get s8Free => 'Free. No account and no payment.';

  @override
  String get s8Private =>
      'Private. The text is written on this phone; no recording and no text is sent anywhere.';

  @override
  String get s8Optional =>
      'Optional. Recording works without it, and you can turn it on or off later in Settings.';

  @override
  String get s8Languages =>
      'It understands English, Serbian, Russian and other European languages, and it makes mistakes, mostly in names and numbers.';

  @override
  String s8Button(int mb) {
    return 'Download $mb MB';
  }

  @override
  String get s8Skip => 'Not now';

  @override
  String get s8Done =>
      'Transcripts are on. The text of a call appears about a minute after it.';

  @override
  String get s8Skipped =>
      'Not downloaded. You can do it any time in Settings → Transcripts.';

  @override
  String get s8Waits =>
      'Optional: the text of your calls, written on this phone.';

  @override
  String get s9Title => 'Notes of calls (optional)';

  @override
  String get s9Text =>
      'Call Recorder can also read each transcript and write short notes: what the call was about, the facts worth keeping, what has to be done, and questions that were left open.';

  @override
  String s9What(int mb) {
    return 'For this the app needs a second model, a language model: one download of $mb MB, best over Wi-Fi.';
  }

  @override
  String get s9Mistakes =>
      'It can miss things or get them wrong. For anything important, listen to the recording. The phone gets warm while it works.';

  @override
  String get s9Done =>
      'Notes are on. They appear after the transcript of a call.';

  @override
  String get s9Skipped =>
      'Not downloaded. You can do it any time in Settings → Notes.';

  @override
  String get s9Waits =>
      'Optional: topic, facts and to-dos of each call. Needs transcripts.';

  @override
  String get recordCalls => 'Record calls';

  @override
  String get recordCallsD => 'Every call, automatically';

  @override
  String get secCalls => 'During and after calls';

  @override
  String get vibrate => 'Vibrate when recording starts';

  @override
  String get vibrateD => 'One short buzz once call audio is arriving';

  @override
  String get badge => 'REC badge on the call screen';

  @override
  String get badgeD => 'Not shown while the phone is locked';

  @override
  String get confirmSaved => 'Confirm each saved call';

  @override
  String get confirmSavedD => 'A quiet notification after you hang up';

  @override
  String get secAudio => 'Audio';

  @override
  String get stereo => 'Separate channels';

  @override
  String get stereoD => 'You in one ear, the other person in the other';

  @override
  String get stereoInfo =>
      'A call has two voices: yours and the other person’s.\n\nOn: each voice is kept apart in the same file. Transcripts are better this way: each voice is written down by itself, with who said what, and less is lost when both talk at once. In headphones you hear yourself in one ear and the other person in the other.\n\nOff: both voices are mixed together, as you hear them in a call. The files are half as large, but a transcript does not say who spoke.\n\nIf you are not sure, leave it on. Applies from the next call.';

  @override
  String infoAbout(String name) {
    return 'What is this: $name';
  }

  @override
  String get quality => 'Quality';

  @override
  String get qualityInfo =>
      'How much detail of the sound is kept in the file. More detail sounds clearer and takes more space.\n\nSmall: 32 kbit per second for each voice, about 29 MB for an hour of calls.\nStandard: 64 kbit per second for each voice, about 58 MB for an hour.\nHigh: 96 kbit per second for each voice, about 86 MB for an hour.\n\nWith “Separate channels” off, the files are half as large.\n\nIf you are not sure, keep Standard. The phone line itself limits the sound, so High makes only a small difference. Calls already recorded do not change.';

  @override
  String get qSmall => 'Small';

  @override
  String get qStandard => 'Standard';

  @override
  String get qHigh => 'High';

  @override
  String mbPerMinute(String mb) {
    return 'About $mb MB per minute. Applies from the next call.';
  }

  @override
  String get secStorage => 'Storage';

  @override
  String get deleteOld => 'Delete old recordings';

  @override
  String get deleteOldD => 'Starred recordings are always kept.';

  @override
  String get deleteOldAsk =>
      'They are older than the time you chose. Their transcripts and notes go with them, and this cannot be undone. From now on recordings of that age are deleted by themselves.';

  @override
  String get never => 'Never';

  @override
  String get after30 => 'After 30 days';

  @override
  String get after90 => 'After 90 days';

  @override
  String get afterYear => 'After a year';

  @override
  String get folder => 'Folder';

  @override
  String get backupAll => 'Back up everything';

  @override
  String get backupAllD =>
      'All recordings, transcripts, notes and stars in one file.';

  @override
  String backupLast(String date) {
    return 'Last backup: $date.';
  }

  @override
  String get backupNever => 'No backup has been made yet.';

  @override
  String backupRunning(int done, int total) {
    return 'Saving the backup… $done of $total';
  }

  @override
  String backupDone(int n) {
    return 'Backup saved. Recordings in it: $n.';
  }

  @override
  String get backupFailed =>
      'The backup was not saved. Check that there is enough free space and try again.';

  @override
  String get restore => 'Restore from a backup';

  @override
  String get restoreD =>
      'Adds the calls from a backup file to this phone. Nothing is deleted.';

  @override
  String restoreRunning(int done) {
    return 'Reading the backup… $done';
  }

  @override
  String restoreDone(int added, int skipped) {
    return 'Recordings added: $added. Already on this phone: $skipped.';
  }

  @override
  String get restoreNotBackup =>
      'This file is not a Call Recorder backup. Nothing was changed.';

  @override
  String get restoreFailed =>
      'The backup could not be read to the end. What was added before that stays.';

  @override
  String get secText => 'Transcripts';

  @override
  String get textOn => 'Transcribe calls';

  @override
  String get textOnD => 'On this phone, after each call';

  @override
  String get speechModel => 'Speech model';

  @override
  String speechMissing(int mb) {
    return 'Not downloaded. $mb MB, once.';
  }

  @override
  String speechDownloading(int done, int total) {
    return 'Downloading… $done of $total MB';
  }

  @override
  String get speechChecking => 'Checking the files…';

  @override
  String get speechReady => 'On this phone. Works without the internet.';

  @override
  String get speechFailedNetwork =>
      'The download stopped. Check the connection and try again: it goes on from where it stopped.';

  @override
  String get speechFailedSpace =>
      'Not enough free space. The speech model takes 700 MB.';

  @override
  String get speechFailedDamaged =>
      'The file arrived damaged and was deleted. Try again.';

  @override
  String get speechUnsupported => 'This phone cannot run the speech model.';

  @override
  String get speechAskTitle => 'Download the speech model?';

  @override
  String speechAskText(int mb) {
    return 'Transcripts are written on this phone, and nothing is sent anywhere. For that a speech model is downloaded once: $mb MB, best over Wi-Fi. It understands English, Serbian and Russian. It makes mistakes, more of them on a bad line.';
  }

  @override
  String get download => 'Download';

  @override
  String get speechDeleteTitle => 'Delete the speech model?';

  @override
  String get speechDeleteText =>
      'New calls will not be transcribed. The transcripts you already have stay.';

  @override
  String textOlder(int n) {
    return 'Calls without a transcript: $n';
  }

  @override
  String get textOlderD => 'Calls recorded before transcripts were turned on';

  @override
  String get textOlderDo => 'Transcribe them';

  @override
  String textWaiting(int n) {
    return 'Transcribing. Calls left: $n';
  }

  @override
  String textWorking(int percent) {
    return 'Transcribing… $percent %';
  }

  @override
  String get textTitle => 'Transcript';

  @override
  String get textNote => 'Transcribed on this phone. It can contain mistakes.';

  @override
  String get textNone => 'No speech was found in this call.';

  @override
  String get textNotYet => 'This call has no transcript yet.';

  @override
  String get textFailed => 'This call could not be transcribed.';

  @override
  String get textRetry => 'Try again';

  @override
  String get textDo => 'Transcribe this call';

  @override
  String busyStep(Object n, Object what) {
    return '$n of 2 · $what';
  }

  @override
  String get readyText => 'Transcript ready';

  @override
  String get readyBoth => 'Transcript and notes ready';

  @override
  String get textQueued => 'Waiting for its turn…';

  @override
  String get textOff =>
      'Transcripts are not set up yet. They are written on this phone by a speech model that is downloaded once.';

  @override
  String get textAgain => 'Transcribe again';

  @override
  String get textAgainAsk => 'Transcribe this call again?';

  @override
  String get textAgainWarning =>
      'The transcript and the notes of this call are deleted and written anew. This takes about a minute.';

  @override
  String get textYou => 'You';

  @override
  String get textOther => 'Other person';

  @override
  String get textSetUp => 'Set up transcripts';

  @override
  String get textFollow => 'Go to the current line';

  @override
  String get textCopy => 'Copy the transcript';

  @override
  String get textCopied => 'Transcript copied';

  @override
  String get secNotes => 'Notes';

  @override
  String get notesOn => 'Write notes of calls';

  @override
  String get notesOnD =>
      'Topic, facts, to-dos and open questions, on this phone, after each transcript';

  @override
  String get notesModel => 'Language model';

  @override
  String get notesNeedText =>
      'Notes are written from transcripts. For new calls, turn on “Transcribe calls” too.';

  @override
  String get notesUnsupported =>
      'This phone cannot run the language model. It needs at least 6 GB of memory.';

  @override
  String get notesFailedSpace =>
      'Not enough free space. The language model takes 2.5 GB.';

  @override
  String get notesAskTitle => 'Download the language model?';

  @override
  String notesAskText(int mb) {
    return 'Notes are written on this phone, and nothing is sent anywhere. For that a language model is downloaded once: $mb MB, best over Wi-Fi. It is free. It can miss things or get them wrong.';
  }

  @override
  String get notesDeleteTitle => 'Delete the language model?';

  @override
  String get notesDeleteText =>
      'New calls will get no notes. The notes you already have stay.';

  @override
  String notesOlder(int n) {
    return 'Transcripts without notes: $n';
  }

  @override
  String get notesOlderD =>
      'The phone works hard and gets warm. Best done while it is charging.';

  @override
  String get notesDo => 'Write notes';

  @override
  String notesWaiting(int n) {
    return 'Writing notes. Calls left: $n';
  }

  @override
  String get notesWorking => 'Writing notes…';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesFacts => 'Facts';

  @override
  String get notesTodo => 'To do';

  @override
  String get notesOpen => 'Left open';

  @override
  String get notesNote =>
      'Written on this phone by a language model. Check anything important in the recording.';

  @override
  String get notesNone => 'Too little was said in this call for notes.';

  @override
  String get notesFailed => 'The notes of this call could not be written.';

  @override
  String get notesSetUp => 'Set up notes';

  @override
  String get notesOffer =>
      'Topic, facts and to-dos can be written from this transcript.';

  @override
  String get notesCopy => 'Copy the notes';

  @override
  String get notesCopied => 'Notes copied';

  @override
  String get searchHintText => 'Name, number or words from a call';

  @override
  String backupFileName(String date) {
    return 'Call Recorder backup $date';
  }

  @override
  String get internalStorage => 'Internal storage';

  @override
  String get secApp => 'App';

  @override
  String get version => 'Version';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String updateHave(Object version) {
    return 'Version $version';
  }

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateLatest => 'You have the latest version';

  @override
  String get updateCant =>
      'Can’t check right now. Check the internet connection.';

  @override
  String get updateAuto => 'Look for new versions automatically';

  @override
  String get updateAutoD =>
      'Asks GitHub, and with a code the update storage, when the app is opened. Nothing about you or your calls is sent';

  @override
  String get updateCode => 'Update code';

  @override
  String get updateCodeNone => 'Not entered. Updates will soon need it';

  @override
  String get updateCodeOn => 'Entered. Updates arrive with it';

  @override
  String get updateCodeOld => 'This code no longer works. Ask for the new one';

  @override
  String get updateCodeAsk =>
      'Type the code you got from the person who gave you the app. Updates will soon arrive only with it.';

  @override
  String get updateCodeSave => 'Save';

  @override
  String get updateCodeShape => 'A code has 16 letters and digits';

  @override
  String get updateCodeWrong =>
      'This code does not fit. Check it with the person who gave you the app';

  @override
  String get updateCodeOffline => 'No connection. Try again';

  @override
  String get updateCodeAccepted => 'Code accepted';

  @override
  String get updateCodeHint => 'Enter the update code to keep getting updates';

  @override
  String get updateCodeEnter => 'Enter the code';

  @override
  String get updateTitle => 'Update Call Recorder?';

  @override
  String get updatingTitle => 'Updating Call Recorder';

  @override
  String updateText(Object next, Object now) {
    return 'Version $next is available. You have $now. Your recordings and settings stay.';
  }

  @override
  String get updateNews => 'What is new';

  @override
  String get updateYes => 'Update';

  @override
  String get updateNo => 'Not now';

  @override
  String updateBytes(Object done, Object total) {
    return '$done of $total MB';
  }

  @override
  String get updateWaiting =>
      'Waiting until the call or its transcript is finished…';

  @override
  String get updateInstalling =>
      'If Android asks, confirm the update. Call Recorder closes while it is updated. If it does not open again by itself, open it.';

  @override
  String get updateFailed =>
      'The update did not work. Nothing has changed, and Call Recorder will offer it again tomorrow.';

  @override
  String get actionDebugging => 'Turn on Wireless debugging';

  @override
  String get actionPairAgain => 'Pair again';

  @override
  String get actionOpenSetup => 'Open the setup';

  @override
  String get cardSetupTitle => 'Set up recording';

  @override
  String get notifTitle => 'Allow notifications first';

  @override
  String get notifText =>
      'While you are in the phone settings, Call Recorder shows the next thing to tap as a notification. The pairing code is typed into a notification too.';

  @override
  String get whatChanges => 'What does this change on my phone?';

  @override
  String get whatChangesText =>
      'The setup turns on two settings of the phone: “Developer options” and, inside them, “Wireless debugging”. Call Recorder connects to them from inside the phone to start its recorder, and allows itself what it needs, installing its own updates included. To undo it, uninstall Call Recorder, turn “Developer options” off in the phone settings and restart the phone.';

  @override
  String get s6Waiting => 'Waiting for your first call…';

  @override
  String get s6Done => 'The first call was recorded.';

  @override
  String get s6Skipped => 'Skipped.';

  @override
  String get s6Skip => 'Skip the test call';

  @override
  String get s6Waits => 'One call shows whether recording works on this phone.';

  @override
  String get doneTitle => 'Recording is on';

  @override
  String get doneText => 'Every call is recorded automatically from now on.';

  @override
  String get keepDone => 'I have done this';

  @override
  String get stepsDone => 'The setup, step by step';

  @override
  String selectedCount(int n) {
    return '$n selected';
  }

  @override
  String deleteManyTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Delete $n recordings?',
      one: 'Delete 1 recording?',
    );
    return '$_temp0';
  }

  @override
  String get permsAllOk => 'All five permissions are granted';

  @override
  String get permsAllOkD =>
      'Notifications, file access, call log, display over other apps, battery.';

  @override
  String get permsShow => 'Show';

  @override
  String get undoSetup => 'Undo the setup';

  @override
  String get undoSetupD => 'How to turn everything off again';

  @override
  String get undoText =>
      'To undo the setup, uninstall Call Recorder, turn “Developer options” off in the phone settings and restart the phone. To only pause recording, turn off “Record calls” at the top of this page.';
}
