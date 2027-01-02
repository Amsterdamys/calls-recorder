import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'l_en.dart';
import 'l_ru.dart';
import 'l_sr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/l.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('sr'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get starting;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get languageSystem;

  /// No description provided for @openAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open the app settings'**
  String get openAppSettings;

  /// No description provided for @openFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this recording'**
  String get openFailed;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete recording?'**
  String get deleteTitle;

  /// No description provided for @deleteFinal.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteFinal;

  /// No description provided for @deleteWithText.
  ///
  /// In en, this message translates to:
  /// **'The transcript and the notes are deleted too. This cannot be undone.'**
  String get deleteWithText;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Not deleted. The phone did not allow it.'**
  String get deleteFailed;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied {number}'**
  String copied(String number);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Name or number'**
  String get searchHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get filterIncoming;

  /// No description provided for @filterOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get filterOutgoing;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @showStarred.
  ///
  /// In en, this message translates to:
  /// **'Show starred only'**
  String get showStarred;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchClose.
  ///
  /// In en, this message translates to:
  /// **'Close the search'**
  String get searchClose;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @emptyIncoming.
  ///
  /// In en, this message translates to:
  /// **'No incoming calls here'**
  String get emptyIncoming;

  /// No description provided for @emptyOutgoing.
  ///
  /// In en, this message translates to:
  /// **'No outgoing calls here'**
  String get emptyOutgoing;

  /// No description provided for @emptyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get emptyNoMatch;

  /// No description provided for @emptyNone.
  ///
  /// In en, this message translates to:
  /// **'No recordings yet'**
  String get emptyNone;

  /// No description provided for @emptyDirectionHint.
  ///
  /// In en, this message translates to:
  /// **'A recording whose direction is not known is only under All.'**
  String get emptyDirectionHint;

  /// No description provided for @emptyNoMatchHint.
  ///
  /// In en, this message translates to:
  /// **'Try a different name or number.'**
  String get emptyNoMatchHint;

  /// No description provided for @emptyNoMatchHintText.
  ///
  /// In en, this message translates to:
  /// **'Try another name, number or word from the call.'**
  String get emptyNoMatchHintText;

  /// No description provided for @emptyStarred.
  ///
  /// In en, this message translates to:
  /// **'No starred recordings'**
  String get emptyStarred;

  /// No description provided for @emptyStarredHint.
  ///
  /// In en, this message translates to:
  /// **'Star a recording in its ⋮ menu and you find it here.'**
  String get emptyStarredHint;

  /// No description provided for @emptyNoAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Allow file access on the Status page so that the recordings can be shown here.'**
  String get emptyNoAccessHint;

  /// No description provided for @emptySetupHint.
  ///
  /// In en, this message translates to:
  /// **'Finish the setup first. After that every call appears here.'**
  String get emptySetupHint;

  /// No description provided for @emptyHint.
  ///
  /// In en, this message translates to:
  /// **'Your calls appear here after you hang up.'**
  String get emptyHint;

  /// No description provided for @unknownNumber.
  ///
  /// In en, this message translates to:
  /// **'Unknown number'**
  String get unknownNumber;

  /// No description provided for @menuStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get menuStar;

  /// No description provided for @menuUnstar.
  ///
  /// In en, this message translates to:
  /// **'Remove star'**
  String get menuUnstar;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @playbackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playbackSpeed;

  /// No description provided for @semDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get semDone;

  /// No description provided for @semOk.
  ///
  /// In en, this message translates to:
  /// **'In order'**
  String get semOk;

  /// No description provided for @semProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get semProblem;

  /// No description provided for @semWaits.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get semWaits;

  /// No description provided for @semIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get semIncoming;

  /// No description provided for @semOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing call'**
  String get semOutgoing;

  /// No description provided for @semStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get semStarred;

  /// No description provided for @semSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get semSelect;

  /// No description provided for @menuCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get menuCall;

  /// No description provided for @dialFailed.
  ///
  /// In en, this message translates to:
  /// **'No phone app was found on this phone.'**
  String get dialFailed;

  /// No description provided for @menuCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get menuCopy;

  /// No description provided for @menuShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get menuShare;

  /// No description provided for @back10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get back10;

  /// No description provided for @forward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get forward10;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @tipReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to record'**
  String get tipReady;

  /// No description provided for @tipReadyUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Ready to record · permissions are missing'**
  String get tipReadyUnfinished;

  /// No description provided for @tipRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording this call'**
  String get tipRecording;

  /// No description provided for @tipStarting.
  ///
  /// In en, this message translates to:
  /// **'Recorder is starting'**
  String get tipStarting;

  /// No description provided for @tipOff.
  ///
  /// In en, this message translates to:
  /// **'Recording is off'**
  String get tipOff;

  /// No description provided for @tipProblem.
  ///
  /// In en, this message translates to:
  /// **'Not recording'**
  String get tipProblem;

  /// No description provided for @cardOffDetail.
  ///
  /// In en, this message translates to:
  /// **'Calls are not being recorded.'**
  String get cardOffDetail;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @cardRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get cardRecording;

  /// No description provided for @cardBothSides.
  ///
  /// In en, this message translates to:
  /// **'Both sides are being captured.'**
  String get cardBothSides;

  /// No description provided for @cardAudioArriving.
  ///
  /// In en, this message translates to:
  /// **'Audio is arriving from the call.'**
  String get cardAudioArriving;

  /// No description provided for @cardStartingTitle.
  ///
  /// In en, this message translates to:
  /// **'Starting to record…'**
  String get cardStartingTitle;

  /// No description provided for @cardStartingDetail.
  ///
  /// In en, this message translates to:
  /// **'Waiting for audio from the call.'**
  String get cardStartingDetail;

  /// No description provided for @cardCallNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'This call is NOT being recorded'**
  String get cardCallNotRecorded;

  /// No description provided for @cardNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No audio is arriving from the call.'**
  String get cardNoAudio;

  /// No description provided for @cardReadyDetail.
  ///
  /// In en, this message translates to:
  /// **'Every call is recorded automatically.'**
  String get cardReadyDetail;

  /// No description provided for @actionSetUp.
  ///
  /// In en, this message translates to:
  /// **'Start the setup'**
  String get actionSetUp;

  /// No description provided for @actionDetails.
  ///
  /// In en, this message translates to:
  /// **'See what is wrong'**
  String get actionDetails;

  /// No description provided for @permsLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 permission is still missing} other{{n} permissions are still missing}}'**
  String permsLeft(int n);

  /// No description provided for @statusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusTitle;

  /// No description provided for @testOk.
  ///
  /// In en, this message translates to:
  /// **'Call audio is available. The next call will be recorded.'**
  String get testOk;

  /// No description provided for @testFailed.
  ///
  /// In en, this message translates to:
  /// **'The test failed: {detail}'**
  String testFailed(String detail);

  /// No description provided for @sectionRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get sectionRecording;

  /// No description provided for @itemSetup.
  ///
  /// In en, this message translates to:
  /// **'One-time setup'**
  String get itemSetup;

  /// No description provided for @itemSetupOk.
  ///
  /// In en, this message translates to:
  /// **'Done. Call Recorder starts the recorder by itself.'**
  String get itemSetupOk;

  /// No description provided for @itemSetupNo.
  ///
  /// In en, this message translates to:
  /// **'Needed once, to get access to call audio.'**
  String get itemSetupNo;

  /// No description provided for @itemRecorder.
  ///
  /// In en, this message translates to:
  /// **'Recorder running'**
  String get itemRecorder;

  /// No description provided for @itemRecorderWaits.
  ///
  /// In en, this message translates to:
  /// **'Starts as soon as the setup is done.'**
  String get itemRecorderWaits;

  /// No description provided for @itemAudio.
  ///
  /// In en, this message translates to:
  /// **'Call audio available'**
  String get itemAudio;

  /// No description provided for @itemAudioOk.
  ///
  /// In en, this message translates to:
  /// **'Checked automatically every few minutes.'**
  String get itemAudioOk;

  /// No description provided for @itemAudioNo.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet.'**
  String get itemAudioNo;

  /// No description provided for @testButton.
  ///
  /// In en, this message translates to:
  /// **'Test call audio now'**
  String get testButton;

  /// No description provided for @testWaits.
  ///
  /// In en, this message translates to:
  /// **'Possible as soon as the recorder is running.'**
  String get testWaits;

  /// No description provided for @sectionPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get sectionPermissions;

  /// No description provided for @permNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permNotifications;

  /// No description provided for @permNotificationsD.
  ///
  /// In en, this message translates to:
  /// **'The status icon and the warning when a call is not recorded.'**
  String get permNotificationsD;

  /// No description provided for @permFiles.
  ///
  /// In en, this message translates to:
  /// **'File access'**
  String get permFiles;

  /// No description provided for @permFilesD.
  ///
  /// In en, this message translates to:
  /// **'Needed to list and play the recordings.'**
  String get permFilesD;

  /// No description provided for @permCallLog.
  ///
  /// In en, this message translates to:
  /// **'Call log'**
  String get permCallLog;

  /// No description provided for @permCallLogD.
  ///
  /// In en, this message translates to:
  /// **'Shows who each call was with.'**
  String get permCallLogD;

  /// No description provided for @permOverlay.
  ///
  /// In en, this message translates to:
  /// **'Display over other apps'**
  String get permOverlay;

  /// No description provided for @permOverlayD.
  ///
  /// In en, this message translates to:
  /// **'The REC badge on the call screen.'**
  String get permOverlayD;

  /// No description provided for @permBattery.
  ///
  /// In en, this message translates to:
  /// **'No battery restrictions'**
  String get permBattery;

  /// No description provided for @permBatteryD.
  ///
  /// In en, this message translates to:
  /// **'Keeps the status and the warnings alive in the background.'**
  String get permBatteryD;

  /// No description provided for @restrictedHint.
  ///
  /// In en, this message translates to:
  /// **'If a switch is greyed out and the phone says “Controlled by Restricted Setting”: open the app settings with the button below, tap ⋮ in the top-right corner and choose “Allow restricted settings”. Then tap “Allow” here again.'**
  String get restrictedHint;

  /// No description provided for @statusFooter.
  ///
  /// In en, this message translates to:
  /// **'After the phone restarts, the recorder starts again by itself as soon as the phone is unlocked and on Wi-Fi. You get a warning notification whenever calls are not being recorded.'**
  String get statusFooter;

  /// No description provided for @setupGuide.
  ///
  /// In en, this message translates to:
  /// **'Setup guide'**
  String get setupGuide;

  /// No description provided for @setupGuideD.
  ///
  /// In en, this message translates to:
  /// **'The steps of the setup and what to do after it'**
  String get setupGuideD;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get setupTitle;

  /// No description provided for @setupLead.
  ///
  /// In en, this message translates to:
  /// **'One setup, about five minutes, no computer. After it every call is recorded by itself.'**
  String get setupLead;

  /// No description provided for @setupIntro.
  ///
  /// In en, this message translates to:
  /// **'Android gives call audio only to its own debugging tools, and the setup connects Call Recorder to them. Some phone makers block this: the test call at the end shows whether it works on your phone.'**
  String get setupIntro;

  /// No description provided for @setupIntroDone.
  ///
  /// In en, this message translates to:
  /// **'After a restart of the phone Call Recorder reconnects by itself, once the phone is unlocked and on Wi-Fi.'**
  String get setupIntroDone;

  /// No description provided for @legalNote.
  ///
  /// In en, this message translates to:
  /// **'In many places it is illegal to record a call without telling the other person. Check the law where you live.'**
  String get legalNote;

  /// No description provided for @namesDiffer.
  ///
  /// In en, this message translates to:
  /// **'The names of these settings can differ a little from phone to phone.'**
  String get namesDiffer;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String stepOf(int n, int total);

  /// No description provided for @stepAuto.
  ///
  /// In en, this message translates to:
  /// **'The phone does this by itself'**
  String get stepAuto;

  /// No description provided for @stepOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get stepOptional;

  /// No description provided for @s1Title.
  ///
  /// In en, this message translates to:
  /// **'Turn on Developer options'**
  String get s1Title;

  /// No description provided for @s1a.
  ///
  /// In en, this message translates to:
  /// **'Tap the button below. The “About phone” page of the phone settings opens.'**
  String get s1a;

  /// No description provided for @s1b.
  ///
  /// In en, this message translates to:
  /// **'Find “Build number” and tap it seven times, until the phone says “You are now a developer!”. The phone may ask for your PIN.'**
  String get s1b;

  /// No description provided for @s1c.
  ///
  /// In en, this message translates to:
  /// **'Come back to this page with the Back button.'**
  String get s1c;

  /// No description provided for @s1Hint.
  ///
  /// In en, this message translates to:
  /// **'On some phones “Build number” is one level deeper, under “Software information”. On Xiaomi, Redmi and POCO phones tap “OS version” (or “MIUI version”) seven times instead.'**
  String get s1Hint;

  /// No description provided for @s1Button.
  ///
  /// In en, this message translates to:
  /// **'Open About phone'**
  String get s1Button;

  /// No description provided for @s2Title.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi-Fi'**
  String get s2Title;

  /// No description provided for @s2Text.
  ///
  /// In en, this message translates to:
  /// **'The setup works only while the phone is on Wi-Fi. Any Wi-Fi network will do. Mobile data is not enough.'**
  String get s2Text;

  /// No description provided for @s2Button.
  ///
  /// In en, this message translates to:
  /// **'Open Wi-Fi settings'**
  String get s2Button;

  /// No description provided for @s3Title.
  ///
  /// In en, this message translates to:
  /// **'Turn on Wireless debugging'**
  String get s3Title;

  /// No description provided for @s3a.
  ///
  /// In en, this message translates to:
  /// **'Tap the button below. “Developer options” opens.'**
  String get s3a;

  /// No description provided for @s3b.
  ///
  /// In en, this message translates to:
  /// **'Find “Wireless debugging” and turn its switch on. If the list does not jump to it by itself, scroll down: it is in the “Debugging” part, right below “USB debugging”.'**
  String get s3b;

  /// No description provided for @s3c.
  ///
  /// In en, this message translates to:
  /// **'If the phone asks “Allow wireless debugging on this network?”, tick “Always allow on this network” and then tap “Allow”.'**
  String get s3c;

  /// No description provided for @s3Button.
  ///
  /// In en, this message translates to:
  /// **'Open Developer options'**
  String get s3Button;

  /// No description provided for @s3CanToggle.
  ///
  /// In en, this message translates to:
  /// **'It is off now. Call Recorder can turn it on by itself.'**
  String get s3CanToggle;

  /// No description provided for @s3Unknown.
  ///
  /// In en, this message translates to:
  /// **'This phone does not tell Call Recorder whether the switch is on. When you have turned it on, tap “It is on, continue”.'**
  String get s3Unknown;

  /// No description provided for @s3Confirm.
  ///
  /// In en, this message translates to:
  /// **'It is on, continue'**
  String get s3Confirm;

  /// No description provided for @s4Title.
  ///
  /// In en, this message translates to:
  /// **'Pair Call Recorder with the phone'**
  String get s4Title;

  /// No description provided for @s4Done.
  ///
  /// In en, this message translates to:
  /// **'The phone trusts Call Recorder.'**
  String get s4Done;

  /// No description provided for @s4Text.
  ///
  /// In en, this message translates to:
  /// **'The phone will show a six-digit code. You type it into a Call Recorder notification, because the code disappears when you leave its screen.'**
  String get s4Text;

  /// No description provided for @s4Button.
  ///
  /// In en, this message translates to:
  /// **'Start pairing'**
  String get s4Button;

  /// No description provided for @s4a.
  ///
  /// In en, this message translates to:
  /// **'Tap the button under this list. “Developer options” opens.'**
  String get s4a;

  /// No description provided for @s4b.
  ///
  /// In en, this message translates to:
  /// **'Find “Wireless debugging” again and tap these words. Tap the text, not the switch.'**
  String get s4b;

  /// No description provided for @s4c.
  ///
  /// In en, this message translates to:
  /// **'Tap “Pair device with pairing code”. A six-digit code appears. Stay on that screen.'**
  String get s4c;

  /// No description provided for @s4d.
  ///
  /// In en, this message translates to:
  /// **'Pull the notifications down from the top of the screen. In the Call Recorder notification tap “Enter code”, type the six digits and send. If the keyboard shows no digits, switch it with the “123” or “?123” key.'**
  String get s4d;

  /// No description provided for @pairWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the code screen…'**
  String get pairWaiting;

  /// No description provided for @pairFound.
  ///
  /// In en, this message translates to:
  /// **'The code screen is open. Type the code into the notification.'**
  String get pairFound;

  /// No description provided for @pairBusy.
  ///
  /// In en, this message translates to:
  /// **'Pairing…'**
  String get pairBusy;

  /// No description provided for @notifOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off, so the notification for the code cannot appear.'**
  String get notifOff;

  /// No description provided for @typeHere.
  ///
  /// In en, this message translates to:
  /// **'No notification? Type the code here'**
  String get typeHere;

  /// No description provided for @typeHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get typeHide;

  /// No description provided for @typeHereHint.
  ///
  /// In en, this message translates to:
  /// **'The code disappears when you leave its screen, so this works only with Settings and Call Recorder side by side in split screen.'**
  String get typeHereHint;

  /// No description provided for @pairingCode.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get pairingCode;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @portHelp.
  ///
  /// In en, this message translates to:
  /// **'The number after the colon'**
  String get portHelp;

  /// No description provided for @pair.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pair;

  /// No description provided for @s5Title.
  ///
  /// In en, this message translates to:
  /// **'The recorder starts'**
  String get s5Title;

  /// No description provided for @s5Done.
  ///
  /// In en, this message translates to:
  /// **'It runs on its own, even when this app is closed.'**
  String get s5Done;

  /// No description provided for @s5Waits.
  ///
  /// In en, this message translates to:
  /// **'It starts by itself right after pairing. There is nothing to do here.'**
  String get s5Waits;

  /// No description provided for @s5Button.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get s5Button;

  /// No description provided for @nextTitle.
  ///
  /// In en, this message translates to:
  /// **'One thing left'**
  String get nextTitle;

  /// No description provided for @nextTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Make a test call'**
  String get nextTestTitle;

  /// No description provided for @nextTestText.
  ///
  /// In en, this message translates to:
  /// **'Call any number and talk for about 20 seconds. One short vibration at the start means that the recording has begun. After you hang up, the call appears in the list. Play it and check that both voices are clear. If the other person is silent or very faint, this phone blocks the method and the app will not work on it.'**
  String get nextTestText;

  /// No description provided for @nextKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop the phone from closing the app'**
  String get nextKeepTitle;

  /// No description provided for @keepHonor.
  ///
  /// In en, this message translates to:
  /// **'Honor and Huawei phones close apps that run in the background. Tap the button below: the list “App launch” opens. Find Call Recorder in it, turn off “Manage automatically”, then turn on “Auto-launch”, “Secondary launch” and “Run in background”. If another page opens, the list is in Settings → Apps → App launch.'**
  String get keepHonor;

  /// No description provided for @keepXiaomi.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi phones close apps that run in the background. Tap the button below, turn on “Autostart”, then open “Battery saver” and choose “No restrictions”.'**
  String get keepXiaomi;

  /// No description provided for @keepSamsung.
  ///
  /// In en, this message translates to:
  /// **'Samsung phones put apps that run in the background to sleep. Tap the button below, open “Battery” and choose “Unrestricted”.'**
  String get keepSamsung;

  /// No description provided for @keepOther.
  ///
  /// In en, this message translates to:
  /// **'Some phones close apps that run in the background. Tap the button below, open the battery settings of the app and choose “Unrestricted”. If the phone has an “Autostart” switch for apps, turn it on for Call Recorder.'**
  String get keepOther;

  /// No description provided for @toRecordings.
  ///
  /// In en, this message translates to:
  /// **'Go to the recordings'**
  String get toRecordings;

  /// No description provided for @moreSteps.
  ///
  /// In en, this message translates to:
  /// **'To finish the setup'**
  String get moreSteps;

  /// No description provided for @setupLater.
  ///
  /// In en, this message translates to:
  /// **'Finish later'**
  String get setupLater;

  /// No description provided for @setupUnfinished.
  ///
  /// In en, this message translates to:
  /// **'The setup is not finished'**
  String get setupUnfinished;

  /// No description provided for @setupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue the setup'**
  String get setupContinue;

  /// No description provided for @s7Why.
  ///
  /// In en, this message translates to:
  /// **'Without this the phone can close Call Recorder after a while. Calls are still recorded, but the status icon disappears and the app can no longer warn you when something is wrong.'**
  String get s7Why;

  /// No description provided for @openAppLaunch.
  ///
  /// In en, this message translates to:
  /// **'Open “App launch”'**
  String get openAppLaunch;

  /// No description provided for @s7Skip.
  ///
  /// In en, this message translates to:
  /// **'Skip this step'**
  String get s7Skip;

  /// No description provided for @stepReopen.
  ///
  /// In en, this message translates to:
  /// **'Do this step now'**
  String get stepReopen;

  /// No description provided for @semSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get semSkipped;

  /// No description provided for @s7Done.
  ///
  /// In en, this message translates to:
  /// **'The phone was told to leave the app running.'**
  String get s7Done;

  /// No description provided for @s7Skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped. If the status icon ever disappears, come back to this step.'**
  String get s7Skipped;

  /// No description provided for @s7Waits.
  ///
  /// In en, this message translates to:
  /// **'Keeps the phone from closing Call Recorder in the background.'**
  String get s7Waits;

  /// No description provided for @s8Title.
  ///
  /// In en, this message translates to:
  /// **'Transcripts of calls (optional)'**
  String get s8Title;

  /// No description provided for @s8Text.
  ///
  /// In en, this message translates to:
  /// **'Call Recorder can write down what was said in every call. Then you can read a call, and find it by any word that was said in it.'**
  String get s8Text;

  /// No description provided for @s8What.
  ///
  /// In en, this message translates to:
  /// **'For this the app needs a speech model: one download of {mb} MB.'**
  String s8What(int mb);

  /// No description provided for @s8Model.
  ///
  /// In en, this message translates to:
  /// **'Model: {name}'**
  String s8Model(String name);

  /// No description provided for @s8Free.
  ///
  /// In en, this message translates to:
  /// **'Free. No account and no payment.'**
  String get s8Free;

  /// No description provided for @s8Private.
  ///
  /// In en, this message translates to:
  /// **'Private. The text is written on this phone; no recording and no text is sent anywhere.'**
  String get s8Private;

  /// No description provided for @s8Optional.
  ///
  /// In en, this message translates to:
  /// **'Optional. Recording works without it, and you can turn it on or off later in Settings.'**
  String get s8Optional;

  /// No description provided for @s8Languages.
  ///
  /// In en, this message translates to:
  /// **'It understands English, Serbian, Russian and other European languages, and it makes mistakes, mostly in names and numbers.'**
  String get s8Languages;

  /// No description provided for @s8Button.
  ///
  /// In en, this message translates to:
  /// **'Download {mb} MB'**
  String s8Button(int mb);

  /// No description provided for @s8Skip.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get s8Skip;

  /// No description provided for @s8Done.
  ///
  /// In en, this message translates to:
  /// **'Transcripts are on. The text of a call appears about a minute after it.'**
  String get s8Done;

  /// No description provided for @s8Skipped.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. You can do it any time in Settings → Transcripts.'**
  String get s8Skipped;

  /// No description provided for @s8Waits.
  ///
  /// In en, this message translates to:
  /// **'Optional: the text of your calls, written on this phone.'**
  String get s8Waits;

  /// No description provided for @s9Title.
  ///
  /// In en, this message translates to:
  /// **'Notes of calls (optional)'**
  String get s9Title;

  /// No description provided for @s9Text.
  ///
  /// In en, this message translates to:
  /// **'Call Recorder can also read each transcript and write short notes: what the call was about, the facts worth keeping, what has to be done, and questions that were left open.'**
  String get s9Text;

  /// No description provided for @s9What.
  ///
  /// In en, this message translates to:
  /// **'For this the app needs a second model, a language model: one download of {mb} MB, best over Wi-Fi.'**
  String s9What(int mb);

  /// No description provided for @s9Mistakes.
  ///
  /// In en, this message translates to:
  /// **'It can miss things or get them wrong. For anything important, listen to the recording. The phone gets warm while it works.'**
  String get s9Mistakes;

  /// No description provided for @s9Done.
  ///
  /// In en, this message translates to:
  /// **'Notes are on. They appear after the transcript of a call.'**
  String get s9Done;

  /// No description provided for @s9Skipped.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. You can do it any time in Settings → Notes.'**
  String get s9Skipped;

  /// No description provided for @s9Waits.
  ///
  /// In en, this message translates to:
  /// **'Optional: topic, facts and to-dos of each call. Needs transcripts.'**
  String get s9Waits;

  /// No description provided for @recordCalls.
  ///
  /// In en, this message translates to:
  /// **'Record calls'**
  String get recordCalls;

  /// No description provided for @recordCallsD.
  ///
  /// In en, this message translates to:
  /// **'Every call, automatically'**
  String get recordCallsD;

  /// No description provided for @secCalls.
  ///
  /// In en, this message translates to:
  /// **'During and after calls'**
  String get secCalls;

  /// No description provided for @vibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate when recording starts'**
  String get vibrate;

  /// No description provided for @vibrateD.
  ///
  /// In en, this message translates to:
  /// **'One short buzz once call audio is arriving'**
  String get vibrateD;

  /// No description provided for @badge.
  ///
  /// In en, this message translates to:
  /// **'REC badge on the call screen'**
  String get badge;

  /// No description provided for @badgeD.
  ///
  /// In en, this message translates to:
  /// **'Not shown while the phone is locked'**
  String get badgeD;

  /// No description provided for @confirmSaved.
  ///
  /// In en, this message translates to:
  /// **'Confirm each saved call'**
  String get confirmSaved;

  /// No description provided for @confirmSavedD.
  ///
  /// In en, this message translates to:
  /// **'A quiet notification after you hang up'**
  String get confirmSavedD;

  /// No description provided for @secAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get secAudio;

  /// No description provided for @stereo.
  ///
  /// In en, this message translates to:
  /// **'Separate channels'**
  String get stereo;

  /// No description provided for @stereoD.
  ///
  /// In en, this message translates to:
  /// **'You in one ear, the other person in the other'**
  String get stereoD;

  /// No description provided for @stereoInfo.
  ///
  /// In en, this message translates to:
  /// **'A call has two voices: yours and the other person’s.\n\nOn: each voice is kept apart in the same file. Transcripts are better this way: each voice is written down by itself, with who said what, and less is lost when both talk at once. In headphones you hear yourself in one ear and the other person in the other.\n\nOff: both voices are mixed together, as you hear them in a call. The files are half as large, but a transcript does not say who spoke.\n\nIf you are not sure, leave it on. Applies from the next call.'**
  String get stereoInfo;

  /// No description provided for @infoAbout.
  ///
  /// In en, this message translates to:
  /// **'What is this: {name}'**
  String infoAbout(String name);

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// No description provided for @qualityInfo.
  ///
  /// In en, this message translates to:
  /// **'How much detail of the sound is kept in the file. More detail sounds clearer and takes more space.\n\nSmall: 32 kbit per second for each voice, about 29 MB for an hour of calls.\nStandard: 64 kbit per second for each voice, about 58 MB for an hour.\nHigh: 96 kbit per second for each voice, about 86 MB for an hour.\n\nWith “Separate channels” off, the files are half as large.\n\nIf you are not sure, keep Standard. The phone line itself limits the sound, so High makes only a small difference. Calls already recorded do not change.'**
  String get qualityInfo;

  /// No description provided for @qSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get qSmall;

  /// No description provided for @qStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get qStandard;

  /// No description provided for @qHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get qHigh;

  /// No description provided for @mbPerMinute.
  ///
  /// In en, this message translates to:
  /// **'About {mb} MB per minute. Applies from the next call.'**
  String mbPerMinute(String mb);

  /// No description provided for @secStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get secStorage;

  /// No description provided for @deleteOld.
  ///
  /// In en, this message translates to:
  /// **'Delete old recordings'**
  String get deleteOld;

  /// No description provided for @deleteOldD.
  ///
  /// In en, this message translates to:
  /// **'Starred recordings are always kept.'**
  String get deleteOldD;

  /// No description provided for @deleteOldAsk.
  ///
  /// In en, this message translates to:
  /// **'They are older than the time you chose. Their transcripts and notes go with them, and this cannot be undone. From now on recordings of that age are deleted by themselves.'**
  String get deleteOldAsk;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @after30.
  ///
  /// In en, this message translates to:
  /// **'After 30 days'**
  String get after30;

  /// No description provided for @after90.
  ///
  /// In en, this message translates to:
  /// **'After 90 days'**
  String get after90;

  /// No description provided for @afterYear.
  ///
  /// In en, this message translates to:
  /// **'After a year'**
  String get afterYear;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @backupAll.
  ///
  /// In en, this message translates to:
  /// **'Back up everything'**
  String get backupAll;

  /// No description provided for @backupAllD.
  ///
  /// In en, this message translates to:
  /// **'All recordings, transcripts, notes and stars in one file.'**
  String get backupAllD;

  /// No description provided for @backupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}.'**
  String backupLast(String date);

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup has been made yet.'**
  String get backupNever;

  /// No description provided for @backupRunning.
  ///
  /// In en, this message translates to:
  /// **'Saving the backup… {done} of {total}'**
  String backupRunning(int done, int total);

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup saved. Recordings in it: {n}.'**
  String backupDone(int n);

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup was not saved. Check that there is enough free space and try again.'**
  String get backupFailed;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get restore;

  /// No description provided for @restoreD.
  ///
  /// In en, this message translates to:
  /// **'Adds the calls from a backup file to this phone. Nothing is deleted.'**
  String get restoreD;

  /// No description provided for @restoreRunning.
  ///
  /// In en, this message translates to:
  /// **'Reading the backup… {done}'**
  String restoreRunning(int done);

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Recordings added: {added}. Already on this phone: {skipped}.'**
  String restoreDone(int added, int skipped);

  /// No description provided for @restoreNotBackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Call Recorder backup. Nothing was changed.'**
  String get restoreNotBackup;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be read to the end. What was added before that stays.'**
  String get restoreFailed;

  /// No description provided for @secText.
  ///
  /// In en, this message translates to:
  /// **'Transcripts'**
  String get secText;

  /// No description provided for @textOn.
  ///
  /// In en, this message translates to:
  /// **'Transcribe calls'**
  String get textOn;

  /// No description provided for @textOnD.
  ///
  /// In en, this message translates to:
  /// **'On this phone, after each call'**
  String get textOnD;

  /// No description provided for @speechModel.
  ///
  /// In en, this message translates to:
  /// **'Speech model'**
  String get speechModel;

  /// No description provided for @speechMissing.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded. {mb} MB, once.'**
  String speechMissing(int mb);

  /// No description provided for @speechDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {done} of {total} MB'**
  String speechDownloading(int done, int total);

  /// No description provided for @speechChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the files…'**
  String get speechChecking;

  /// No description provided for @speechReady.
  ///
  /// In en, this message translates to:
  /// **'On this phone. Works without the internet.'**
  String get speechReady;

  /// No description provided for @speechFailedNetwork.
  ///
  /// In en, this message translates to:
  /// **'The download stopped. Check the connection and try again: it goes on from where it stopped.'**
  String get speechFailedNetwork;

  /// No description provided for @speechFailedSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space. The speech model takes 700 MB.'**
  String get speechFailedSpace;

  /// No description provided for @speechFailedDamaged.
  ///
  /// In en, this message translates to:
  /// **'The file arrived damaged and was deleted. Try again.'**
  String get speechFailedDamaged;

  /// No description provided for @speechUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot run the speech model.'**
  String get speechUnsupported;

  /// No description provided for @speechAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the speech model?'**
  String get speechAskTitle;

  /// No description provided for @speechAskText.
  ///
  /// In en, this message translates to:
  /// **'Transcripts are written on this phone, and nothing is sent anywhere. For that a speech model is downloaded once: {mb} MB, best over Wi-Fi. It understands English, Serbian and Russian. It makes mistakes, more of them on a bad line.'**
  String speechAskText(int mb);

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @speechDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the speech model?'**
  String get speechDeleteTitle;

  /// No description provided for @speechDeleteText.
  ///
  /// In en, this message translates to:
  /// **'New calls will not be transcribed. The transcripts you already have stay.'**
  String get speechDeleteText;

  /// No description provided for @textOlder.
  ///
  /// In en, this message translates to:
  /// **'Calls without a transcript: {n}'**
  String textOlder(int n);

  /// No description provided for @textOlderD.
  ///
  /// In en, this message translates to:
  /// **'Calls recorded before transcripts were turned on'**
  String get textOlderD;

  /// No description provided for @textOlderDo.
  ///
  /// In en, this message translates to:
  /// **'Transcribe them'**
  String get textOlderDo;

  /// No description provided for @textWaiting.
  ///
  /// In en, this message translates to:
  /// **'Transcribing. Calls left: {n}'**
  String textWaiting(int n);

  /// No description provided for @textWorking.
  ///
  /// In en, this message translates to:
  /// **'Transcribing… {percent} %'**
  String textWorking(int percent);

  /// No description provided for @textTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get textTitle;

  /// No description provided for @textNote.
  ///
  /// In en, this message translates to:
  /// **'Transcribed on this phone. It can contain mistakes.'**
  String get textNote;

  /// No description provided for @textNone.
  ///
  /// In en, this message translates to:
  /// **'No speech was found in this call.'**
  String get textNone;

  /// No description provided for @textNotYet.
  ///
  /// In en, this message translates to:
  /// **'This call has no transcript yet.'**
  String get textNotYet;

  /// No description provided for @textFailed.
  ///
  /// In en, this message translates to:
  /// **'This call could not be transcribed.'**
  String get textFailed;

  /// No description provided for @textRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get textRetry;

  /// No description provided for @textDo.
  ///
  /// In en, this message translates to:
  /// **'Transcribe this call'**
  String get textDo;

  /// No description provided for @busyStep.
  ///
  /// In en, this message translates to:
  /// **'{n} of 2 · {what}'**
  String busyStep(Object n, Object what);

  /// No description provided for @readyText.
  ///
  /// In en, this message translates to:
  /// **'Transcript ready'**
  String get readyText;

  /// No description provided for @readyBoth.
  ///
  /// In en, this message translates to:
  /// **'Transcript and notes ready'**
  String get readyBoth;

  /// No description provided for @textQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting for its turn…'**
  String get textQueued;

  /// No description provided for @textOff.
  ///
  /// In en, this message translates to:
  /// **'Transcripts are not set up yet. They are written on this phone by a speech model that is downloaded once.'**
  String get textOff;

  /// No description provided for @textAgain.
  ///
  /// In en, this message translates to:
  /// **'Transcribe again'**
  String get textAgain;

  /// No description provided for @textAgainAsk.
  ///
  /// In en, this message translates to:
  /// **'Transcribe this call again?'**
  String get textAgainAsk;

  /// No description provided for @textAgainWarning.
  ///
  /// In en, this message translates to:
  /// **'The transcript and the notes of this call are deleted and written anew. This takes about a minute.'**
  String get textAgainWarning;

  /// No description provided for @textYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get textYou;

  /// No description provided for @textOther.
  ///
  /// In en, this message translates to:
  /// **'Other person'**
  String get textOther;

  /// No description provided for @textSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up transcripts'**
  String get textSetUp;

  /// No description provided for @textFollow.
  ///
  /// In en, this message translates to:
  /// **'Go to the current line'**
  String get textFollow;

  /// No description provided for @textCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the transcript'**
  String get textCopy;

  /// No description provided for @textCopied.
  ///
  /// In en, this message translates to:
  /// **'Transcript copied'**
  String get textCopied;

  /// No description provided for @secNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get secNotes;

  /// No description provided for @notesOn.
  ///
  /// In en, this message translates to:
  /// **'Write notes of calls'**
  String get notesOn;

  /// No description provided for @notesOnD.
  ///
  /// In en, this message translates to:
  /// **'Topic, facts, to-dos and open questions, on this phone, after each transcript'**
  String get notesOnD;

  /// No description provided for @notesModel.
  ///
  /// In en, this message translates to:
  /// **'Language model'**
  String get notesModel;

  /// No description provided for @notesNeedText.
  ///
  /// In en, this message translates to:
  /// **'Notes are written from transcripts. For new calls, turn on “Transcribe calls” too.'**
  String get notesNeedText;

  /// No description provided for @notesUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot run the language model. It needs at least 6 GB of memory.'**
  String get notesUnsupported;

  /// No description provided for @notesFailedSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space. The language model takes 2.5 GB.'**
  String get notesFailedSpace;

  /// No description provided for @notesAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the language model?'**
  String get notesAskTitle;

  /// No description provided for @notesAskText.
  ///
  /// In en, this message translates to:
  /// **'Notes are written on this phone, and nothing is sent anywhere. For that a language model is downloaded once: {mb} MB, best over Wi-Fi. It is free. It can miss things or get them wrong.'**
  String notesAskText(int mb);

  /// No description provided for @notesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the language model?'**
  String get notesDeleteTitle;

  /// No description provided for @notesDeleteText.
  ///
  /// In en, this message translates to:
  /// **'New calls will get no notes. The notes you already have stay.'**
  String get notesDeleteText;

  /// No description provided for @notesOlder.
  ///
  /// In en, this message translates to:
  /// **'Transcripts without notes: {n}'**
  String notesOlder(int n);

  /// No description provided for @notesOlderD.
  ///
  /// In en, this message translates to:
  /// **'The phone works hard and gets warm. Best done while it is charging.'**
  String get notesOlderD;

  /// No description provided for @notesDo.
  ///
  /// In en, this message translates to:
  /// **'Write notes'**
  String get notesDo;

  /// No description provided for @notesWaiting.
  ///
  /// In en, this message translates to:
  /// **'Writing notes. Calls left: {n}'**
  String notesWaiting(int n);

  /// No description provided for @notesWorking.
  ///
  /// In en, this message translates to:
  /// **'Writing notes…'**
  String get notesWorking;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @notesFacts.
  ///
  /// In en, this message translates to:
  /// **'Facts'**
  String get notesFacts;

  /// No description provided for @notesTodo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get notesTodo;

  /// No description provided for @notesOpen.
  ///
  /// In en, this message translates to:
  /// **'Left open'**
  String get notesOpen;

  /// No description provided for @notesNote.
  ///
  /// In en, this message translates to:
  /// **'Written on this phone by a language model. Check anything important in the recording.'**
  String get notesNote;

  /// No description provided for @notesNone.
  ///
  /// In en, this message translates to:
  /// **'Too little was said in this call for notes.'**
  String get notesNone;

  /// No description provided for @notesFailed.
  ///
  /// In en, this message translates to:
  /// **'The notes of this call could not be written.'**
  String get notesFailed;

  /// No description provided for @notesSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up notes'**
  String get notesSetUp;

  /// No description provided for @notesOffer.
  ///
  /// In en, this message translates to:
  /// **'Topic, facts and to-dos can be written from this transcript.'**
  String get notesOffer;

  /// No description provided for @notesCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the notes'**
  String get notesCopy;

  /// No description provided for @notesCopied.
  ///
  /// In en, this message translates to:
  /// **'Notes copied'**
  String get notesCopied;

  /// No description provided for @searchHintText.
  ///
  /// In en, this message translates to:
  /// **'Name, number or words from a call'**
  String get searchHintText;

  /// No description provided for @backupFileName.
  ///
  /// In en, this message translates to:
  /// **'Call Recorder backup {date}'**
  String backupFileName(String date);

  /// No description provided for @internalStorage.
  ///
  /// In en, this message translates to:
  /// **'Internal storage'**
  String get internalStorage;

  /// No description provided for @secApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get secApp;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateHave.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String updateHave(Object version);

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateLatest.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version'**
  String get updateLatest;

  /// No description provided for @updateCant.
  ///
  /// In en, this message translates to:
  /// **'Can’t check right now. Check the internet connection.'**
  String get updateCant;

  /// No description provided for @updateAuto.
  ///
  /// In en, this message translates to:
  /// **'Look for new versions automatically'**
  String get updateAuto;

  /// No description provided for @updateAutoD.
  ///
  /// In en, this message translates to:
  /// **'Asks GitHub, and with a code the update storage, when the app is opened. Nothing about you or your calls is sent'**
  String get updateAutoD;

  /// No description provided for @updateCode.
  ///
  /// In en, this message translates to:
  /// **'Update code'**
  String get updateCode;

  /// No description provided for @updateCodeNone.
  ///
  /// In en, this message translates to:
  /// **'Not entered. Updates will soon need it'**
  String get updateCodeNone;

  /// No description provided for @updateCodeOn.
  ///
  /// In en, this message translates to:
  /// **'Entered. Updates arrive with it'**
  String get updateCodeOn;

  /// No description provided for @updateCodeOld.
  ///
  /// In en, this message translates to:
  /// **'This code no longer works. Ask for the new one'**
  String get updateCodeOld;

  /// No description provided for @updateCodeAsk.
  ///
  /// In en, this message translates to:
  /// **'Type the code you got from the person who gave you the app. Updates will soon arrive only with it.'**
  String get updateCodeAsk;

  /// No description provided for @updateCodeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get updateCodeSave;

  /// No description provided for @updateCodeShape.
  ///
  /// In en, this message translates to:
  /// **'A code has 16 letters and digits'**
  String get updateCodeShape;

  /// No description provided for @updateCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'This code does not fit. Check it with the person who gave you the app'**
  String get updateCodeWrong;

  /// No description provided for @updateCodeOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again'**
  String get updateCodeOffline;

  /// No description provided for @updateCodeAccepted.
  ///
  /// In en, this message translates to:
  /// **'Code accepted'**
  String get updateCodeAccepted;

  /// No description provided for @updateCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the update code to keep getting updates'**
  String get updateCodeHint;

  /// No description provided for @updateCodeEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get updateCodeEnter;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Call Recorder?'**
  String get updateTitle;

  /// No description provided for @updatingTitle.
  ///
  /// In en, this message translates to:
  /// **'Updating Call Recorder'**
  String get updatingTitle;

  /// No description provided for @updateText.
  ///
  /// In en, this message translates to:
  /// **'Version {next} is available. You have {now}. Your recordings and settings stay.'**
  String updateText(Object next, Object now);

  /// No description provided for @updateNews.
  ///
  /// In en, this message translates to:
  /// **'What is new'**
  String get updateNews;

  /// No description provided for @updateYes.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateYes;

  /// No description provided for @updateNo.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get updateNo;

  /// No description provided for @updateBytes.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} MB'**
  String updateBytes(Object done, Object total);

  /// No description provided for @updateWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting until the call or its transcript is finished…'**
  String get updateWaiting;

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'If Android asks, confirm the update. Call Recorder closes while it is updated. If it does not open again by itself, open it.'**
  String get updateInstalling;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update did not work. Nothing has changed, and Call Recorder will offer it again tomorrow.'**
  String get updateFailed;

  /// No description provided for @actionDebugging.
  ///
  /// In en, this message translates to:
  /// **'Turn on Wireless debugging'**
  String get actionDebugging;

  /// No description provided for @actionPairAgain.
  ///
  /// In en, this message translates to:
  /// **'Pair again'**
  String get actionPairAgain;

  /// No description provided for @actionOpenSetup.
  ///
  /// In en, this message translates to:
  /// **'Open the setup'**
  String get actionOpenSetup;

  /// No description provided for @cardSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up recording'**
  String get cardSetupTitle;

  /// No description provided for @notifTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications first'**
  String get notifTitle;

  /// No description provided for @notifText.
  ///
  /// In en, this message translates to:
  /// **'While you are in the phone settings, Call Recorder shows the next thing to tap as a notification. The pairing code is typed into a notification too.'**
  String get notifText;

  /// No description provided for @whatChanges.
  ///
  /// In en, this message translates to:
  /// **'What does this change on my phone?'**
  String get whatChanges;

  /// No description provided for @whatChangesText.
  ///
  /// In en, this message translates to:
  /// **'The setup turns on two settings of the phone: “Developer options” and, inside them, “Wireless debugging”. Call Recorder connects to them from inside the phone to start its recorder, and allows itself what it needs, installing its own updates included. To undo it, uninstall Call Recorder, turn “Developer options” off in the phone settings and restart the phone.'**
  String get whatChangesText;

  /// No description provided for @s6Waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your first call…'**
  String get s6Waiting;

  /// No description provided for @s6Done.
  ///
  /// In en, this message translates to:
  /// **'The first call was recorded.'**
  String get s6Done;

  /// No description provided for @s6Skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped.'**
  String get s6Skipped;

  /// No description provided for @s6Skip.
  ///
  /// In en, this message translates to:
  /// **'Skip the test call'**
  String get s6Skip;

  /// No description provided for @s6Waits.
  ///
  /// In en, this message translates to:
  /// **'One call shows whether recording works on this phone.'**
  String get s6Waits;

  /// No description provided for @doneTitle.
  ///
  /// In en, this message translates to:
  /// **'Recording is on'**
  String get doneTitle;

  /// No description provided for @doneText.
  ///
  /// In en, this message translates to:
  /// **'Every call is recorded automatically from now on.'**
  String get doneText;

  /// No description provided for @keepDone.
  ///
  /// In en, this message translates to:
  /// **'I have done this'**
  String get keepDone;

  /// No description provided for @stepsDone.
  ///
  /// In en, this message translates to:
  /// **'The setup, step by step'**
  String get stepsDone;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{n} selected'**
  String selectedCount(int n);

  /// No description provided for @deleteManyTitle.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Delete 1 recording?} other{Delete {n} recordings?}}'**
  String deleteManyTitle(int n);

  /// No description provided for @permsAllOk.
  ///
  /// In en, this message translates to:
  /// **'All five permissions are granted'**
  String get permsAllOk;

  /// No description provided for @permsAllOkD.
  ///
  /// In en, this message translates to:
  /// **'Notifications, file access, call log, display over other apps, battery.'**
  String get permsAllOkD;

  /// No description provided for @permsShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get permsShow;

  /// No description provided for @undoSetup.
  ///
  /// In en, this message translates to:
  /// **'Undo the setup'**
  String get undoSetup;

  /// No description provided for @undoSetupD.
  ///
  /// In en, this message translates to:
  /// **'How to turn everything off again'**
  String get undoSetupD;

  /// No description provided for @undoText.
  ///
  /// In en, this message translates to:
  /// **'To undo the setup, uninstall Call Recorder, turn “Developer options” off in the phone settings and restart the phone. To only pause recording, turn off “Record calls” at the top of this page.'**
  String get undoText;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'sr'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
    case 'ru':
      return LRu();
    case 'sr':
      return LSr();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
