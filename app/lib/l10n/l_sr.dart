// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class LSr extends L {
  LSr([String locale = 'sr']) : super(locale);

  @override
  String get cancel => 'Otkaži';

  @override
  String get delete => 'Izbriši';

  @override
  String get allow => 'Dozvoli';

  @override
  String get close => 'Zatvori';

  @override
  String get starting => 'Pokretanje…';

  @override
  String get settings => 'Podešavanja';

  @override
  String get language => 'Jezik';

  @override
  String get languageSystem => 'Kao na telefonu';

  @override
  String get openAppSettings => 'Otvori podešavanja aplikacije';

  @override
  String get openFailed => 'Otvaranje snimka nije uspelo';

  @override
  String get deleteTitle => 'Izbrisati snimak?';

  @override
  String get deleteFinal => 'To se ne može poništiti.';

  @override
  String get deleteWithText =>
      'Brišu se i transkript i beleške. To se ne može poništiti.';

  @override
  String get deleteFailed => 'Nije izbrisano. Telefon to nije dozvolio.';

  @override
  String copied(String number) {
    return 'Kopirano: $number';
  }

  @override
  String get searchHint => 'Ime ili broj';

  @override
  String get filterAll => 'Svi';

  @override
  String get filterIncoming => 'Dolazni';

  @override
  String get filterOutgoing => 'Odlazni';

  @override
  String get showAll => 'Prikaži sve';

  @override
  String get showStarred => 'Prikaži samo označene';

  @override
  String get search => 'Pretraga';

  @override
  String get searchClose => 'Zatvori pretragu';

  @override
  String get searchClear => 'Obriši';

  @override
  String get emptyIncoming => 'Nema dolaznih poziva';

  @override
  String get emptyOutgoing => 'Nema odlaznih poziva';

  @override
  String get emptyNoMatch => 'Nema rezultata';

  @override
  String get emptyNone => 'Još nema snimaka';

  @override
  String get emptyDirectionHint =>
      'Snimak čiji smer nije poznat prikazan je samo pod „Svi“.';

  @override
  String get emptyNoMatchHint => 'Probajte drugo ime ili broj.';

  @override
  String get emptyNoMatchHintText =>
      'Probajte drugo ime, broj ili reč iz razgovora.';

  @override
  String get emptyStarred => 'Nema označenih snimaka';

  @override
  String get emptyStarredHint =>
      'Označite snimak u njegovom meniju ⋮ i naći ćete ga ovde.';

  @override
  String get emptyNoAccessHint =>
      'Dozvolite pristup datotekama na stranici „Stanje“ da bi se snimci ovde prikazivali.';

  @override
  String get emptySetupHint =>
      'Prvo završite podešavanje. Posle toga se svaki poziv pojavljuje ovde.';

  @override
  String get emptyHint => 'Pozivi se pojavljuju ovde kada prekinete vezu.';

  @override
  String get unknownNumber => 'Nepoznat broj';

  @override
  String get menuStar => 'Označi';

  @override
  String get menuUnstar => 'Ukloni oznaku';

  @override
  String get play => 'Pusti';

  @override
  String get pause => 'Pauza';

  @override
  String get playbackSpeed => 'Brzina reprodukcije';

  @override
  String get semDone => 'Urađeno';

  @override
  String get semOk => 'U redu';

  @override
  String get semProblem => 'Problem';

  @override
  String get semWaits => 'Čeka';

  @override
  String get semIncoming => 'Dolazni poziv';

  @override
  String get semOutgoing => 'Odlazni poziv';

  @override
  String get semStarred => 'Označeno';

  @override
  String get semSelect => 'Izaberi';

  @override
  String get menuCall => 'Pozovi';

  @override
  String get dialFailed =>
      'Na ovom telefonu nije pronađena aplikacija za pozive.';

  @override
  String get menuCopy => 'Kopiraj broj';

  @override
  String get menuShare => 'Podeli';

  @override
  String get back10 => 'Nazad 10 sekundi';

  @override
  String get forward10 => 'Napred 10 sekundi';

  @override
  String get today => 'Danas';

  @override
  String get yesterday => 'Juče';

  @override
  String get tipReady => 'Spremno za snimanje';

  @override
  String get tipReadyUnfinished => 'Spremno za snimanje · nedostaju dozvole';

  @override
  String get tipRecording => 'Ovaj poziv se snima';

  @override
  String get tipStarting => 'Snimanje se pokreće';

  @override
  String get tipOff => 'Snimanje je isključeno';

  @override
  String get tipProblem => 'Ne snima se';

  @override
  String get cardOffDetail => 'Pozivi se ne snimaju.';

  @override
  String get turnOn => 'Uključi';

  @override
  String get cardRecording => 'Snimanje';

  @override
  String get cardBothSides => 'Snimaju se oba sagovornika.';

  @override
  String get cardAudioArriving => 'Zvuk poziva stiže.';

  @override
  String get cardStartingTitle => 'Snimanje počinje…';

  @override
  String get cardStartingDetail => 'Čeka se zvuk poziva.';

  @override
  String get cardCallNotRecorded => 'Ovaj poziv se NE snima';

  @override
  String get cardNoAudio => 'Zvuk poziva ne stiže.';

  @override
  String get cardReadyDetail => 'Svaki poziv se snima automatski.';

  @override
  String get actionSetUp => 'Započni podešavanje';

  @override
  String get actionDetails => 'Pogledaj šta nije u redu';

  @override
  String permsLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Nedostaje $n dozvola',
      few: 'Nedostaju $n dozvole',
      one: 'Nedostaje $n dozvola',
    );
    return '$_temp0';
  }

  @override
  String get statusTitle => 'Stanje';

  @override
  String get testOk =>
      'Zvuk poziva je dostupan. Sledeći poziv će biti snimljen.';

  @override
  String testFailed(String detail) {
    return 'Provera nije uspela: $detail';
  }

  @override
  String get sectionRecording => 'Snimanje';

  @override
  String get itemSetup => 'Početno podešavanje';

  @override
  String get itemSetupOk => 'Završeno. Call Recorder sam pokreće snimanje.';

  @override
  String get itemSetupNo =>
      'Potrebno jednom, da bi se dobio pristup zvuku poziva.';

  @override
  String get itemRecorder => 'Snimanje je pokrenuto';

  @override
  String get itemRecorderWaits => 'Pokreće se čim se podešavanje završi.';

  @override
  String get itemAudio => 'Zvuk poziva je dostupan';

  @override
  String get itemAudioOk => 'Proverava se automatski svakih nekoliko minuta.';

  @override
  String get itemAudioNo => 'Još nije provereno.';

  @override
  String get testButton => 'Proveri zvuk poziva sada';

  @override
  String get testWaits => 'Moguće čim se snimanje pokrene.';

  @override
  String get sectionPermissions => 'Dozvole';

  @override
  String get permNotifications => 'Obaveštenja';

  @override
  String get permNotificationsD =>
      'Ikona stanja i upozorenje kada se poziv ne snima.';

  @override
  String get permFiles => 'Pristup datotekama';

  @override
  String get permFilesD => 'Potreban za prikaz i puštanje snimaka.';

  @override
  String get permCallLog => 'Evidencija poziva';

  @override
  String get permCallLogD => 'Prikazuje sa kim je bio svaki poziv.';

  @override
  String get permOverlay => 'Prikaz preko drugih aplikacija';

  @override
  String get permOverlayD => 'Oznaka REC na ekranu poziva.';

  @override
  String get permBattery => 'Bez ograničenja baterije';

  @override
  String get permBatteryD => 'Da bi stanje i upozorenja radili u pozadini.';

  @override
  String get restrictedHint =>
      'Ako je prekidač siv i telefon javlja „Kontrolišu ograničena podešavanja“: otvorite podešavanja aplikacije dugmetom ispod, dodirnite ⋮ u gornjem desnom uglu i izaberite „Dozvolite ograničena podešavanja“. Zatim ovde ponovo dodirnite „Dozvoli“.';

  @override
  String get statusFooter =>
      'Posle restartovanja telefona snimanje se samo pokreće čim se telefon otključa i poveže na Wi-Fi. Kada se pozivi ne snimaju, dobijate obaveštenje sa upozorenjem.';

  @override
  String get setupGuide => 'Uputstvo za podešavanje';

  @override
  String get setupGuideD => 'Koraci podešavanja i šta uraditi posle';

  @override
  String get setupTitle => 'Podešavanje';

  @override
  String get setupLead =>
      'Jedno podešavanje, oko pet minuta, bez računara. Posle njega se svaki poziv snima sam.';

  @override
  String get setupIntro =>
      'Android daje zvuk poziva samo svojim alatima za otklanjanje grešaka, a podešavanje povezuje Call Recorder sa njima. Neki proizvođači blokiraju ovaj način: probni poziv na kraju pokazuje da li radi na vašem telefonu.';

  @override
  String get setupIntroDone =>
      'Posle restartovanja telefona Call Recorder se sam povezuje čim se telefon otključa i poveže na Wi-Fi.';

  @override
  String get legalNote =>
      'U mnogim zemljama je zabranjeno snimati razgovor bez znanja sagovornika. Proverite zakon tamo gde živite.';

  @override
  String get namesDiffer =>
      'Nazivi ovih podešavanja mogu se malo razlikovati od telefona do telefona.';

  @override
  String stepOf(int n, int total) {
    return 'Korak $n od $total';
  }

  @override
  String get stepAuto => 'Telefon ovo radi sam';

  @override
  String get stepOptional => 'Po želji';

  @override
  String get s1Title => 'Uključite opcije za programere';

  @override
  String get s1a =>
      'Dodirnite dugme ispod. Otvoriće se stranica „O telefonu“ u podešavanjima telefona.';

  @override
  String get s1b =>
      'Pronađite „Broj verzije“ i dodirnite ga sedam puta, dok telefon ne napiše „Postali ste programer!“. Telefon može da zatraži PIN.';

  @override
  String get s1c => 'Vratite se na ovu stranicu dugmetom „Nazad“.';

  @override
  String get s1Hint =>
      'Na nekim telefonima „Broj verzije“ je jedan nivo dublje, u odeljku „Informacije o softveru“. Na telefonima Xiaomi, Redmi i POCO umesto toga dodirnite sedam puta „OS verzija“ (ili „MIUI verzija“).';

  @override
  String get s1Button => 'Otvori „O telefonu“';

  @override
  String get s2Title => 'Povežite se na Wi-Fi';

  @override
  String get s2Text =>
      'Podešavanje radi samo dok je telefon povezan na Wi-Fi. Može bilo koja Wi-Fi mreža. Mobilni internet nije dovoljan.';

  @override
  String get s2Button => 'Otvori Wi-Fi podešavanja';

  @override
  String get s3Title => 'Uključite bežično otklanjanje grešaka';

  @override
  String get s3a =>
      'Dodirnite dugme ispod. Otvoriće se „Opcije za programere“.';

  @override
  String get s3b =>
      'Pronađite stavku „Bežično otklanjanje grešaka“ i uključite prekidač. Ako lista sama ne pređe na nju, pomerite je nadole: stavka je u delu „Otklanjanje grešaka“, odmah ispod stavke „Otklanjanje USB grešaka“.';

  @override
  String get s3c =>
      'Ako telefon pita „Želite da dozvolite bežično otklanjanje grešaka na ovoj mreži?“, označite „Uvek dozvoli na ovoj mreži“ i dodirnite „Dozvoli“.';

  @override
  String get s3Button => 'Otvori „Opcije za programere“';

  @override
  String get s3CanToggle =>
      'Trenutno je isključeno. Call Recorder može sam da ga uključi.';

  @override
  String get s3Unknown =>
      'Ovaj telefon ne javlja aplikaciji da li je prekidač uključen. Kada ga uključite, dodirnite „Uključeno je, nastavi“.';

  @override
  String get s3Confirm => 'Uključeno je, nastavi';

  @override
  String get s4Title => 'Uparite Call Recorder sa telefonom';

  @override
  String get s4Done => 'Telefon veruje aplikaciji Call Recorder.';

  @override
  String get s4Text =>
      'Telefon će prikazati šestocifreni kôd. Unosi se u obaveštenje aplikacije Call Recorder, jer kôd nestaje kada napustite njegov ekran.';

  @override
  String get s4Button => 'Započni uparivanje';

  @override
  String get s4a =>
      'Dodirnite dugme ispod ove liste. Otvoriće se „Opcije za programere“.';

  @override
  String get s4b =>
      'Ponovo pronađite stavku „Bežično otklanjanje grešaka“ i dodirnite te reči. Treba dodirnuti tekst, a ne prekidač.';

  @override
  String get s4c =>
      'Dodirnite „Uparite uređaj pomoću koda za uparivanje“. Pojaviće se šestocifreni kôd. Ostanite na tom ekranu.';

  @override
  String get s4d =>
      'Povucite obaveštenja nadole sa vrha ekrana. U obaveštenju aplikacije Call Recorder dodirnite „Unesi kôd“, unesite šest cifara i pošaljite. Ako na tastaturi nema cifara, prebacite je tasterom „123“ ili „?123“.';

  @override
  String get pairWaiting => 'Čeka se ekran sa kodom…';

  @override
  String get pairFound =>
      'Ekran sa kodom je otvoren. Unesite kôd u obaveštenje.';

  @override
  String get pairBusy => 'Uparivanje…';

  @override
  String get notifOff =>
      'Obaveštenja su isključena, pa obaveštenje za unos koda ne može da se pojavi.';

  @override
  String get typeHere => 'Obaveštenje se nije pojavilo? Unesite kôd ovde';

  @override
  String get typeHide => 'Sakrij';

  @override
  String get typeHereHint =>
      'Kôd nestaje kada napustite njegov ekran, pa ovo radi samo kada su Podešavanja i Call Recorder otvoreni jedno pored drugog na podeljenom ekranu.';

  @override
  String get pairingCode => 'Kôd za uparivanje';

  @override
  String get port => 'Port';

  @override
  String get portHelp => 'Broj posle dve tačke';

  @override
  String get pair => 'Upari';

  @override
  String get s5Title => 'Pokretanje snimanja';

  @override
  String get s5Done =>
      'Snimanje radi samo, čak i kada je ova aplikacija zatvorena.';

  @override
  String get s5Waits =>
      'Pokreće se samo odmah posle uparivanja. Ovde ne treba ništa raditi.';

  @override
  String get s5Button => 'Pokreni ponovo';

  @override
  String get nextTitle => 'Ostala je još jedna stvar';

  @override
  String get nextTestTitle => 'Obavite probni poziv';

  @override
  String get nextTestText =>
      'Pozovite bilo koji broj i razgovarajte oko 20 sekundi. Jedna kratka vibracija na početku znači da je snimanje počelo. Kada prekinete vezu, poziv se pojavljuje na listi. Pustite ga i proverite da li se oba glasa jasno čuju. Ako se sagovornik ne čuje ili se čuje veoma tiho, ovaj telefon blokira ovaj način i aplikacija na njemu neće raditi.';

  @override
  String get nextKeepTitle => 'Sprečite telefon da zatvara aplikaciju';

  @override
  String get keepHonor =>
      'Telefoni Honor i Huawei zatvaraju aplikacije koje rade u pozadini. Dodirnite dugme ispod: otvara se lista „Pokretanje aplikacija“. Pronađite u njoj Call Recorder, isključite automatsko upravljanje, zatim uključite automatsko pokretanje, sekundarno pokretanje i rad u pozadini. Ako se otvori druga stranica, lista je u Podešavanja → Aplikacije → Pokretanje aplikacija.';

  @override
  String get keepXiaomi =>
      'Telefoni Xiaomi zatvaraju aplikacije koje rade u pozadini. Dodirnite dugme ispod, uključite „Automatsko pokretanje“, zatim otvorite „Ušteda baterije“ i izaberite „Nema ograničenja“.';

  @override
  String get keepSamsung =>
      'Telefoni Samsung uspavljuju aplikacije koje rade u pozadini. Dodirnite dugme ispod, otvorite „Baterija“ i izaberite opciju bez ograničenja.';

  @override
  String get keepOther =>
      'Neki telefoni zatvaraju aplikacije koje rade u pozadini. Dodirnite dugme ispod, otvorite podešavanja baterije za aplikaciju i izaberite „Neograničeno“. Ako telefon ima prekidač za automatsko pokretanje aplikacija, uključite ga za Call Recorder.';

  @override
  String get toRecordings => 'Idi na snimke';

  @override
  String get moreSteps => 'Da završite podešavanje';

  @override
  String get setupLater => 'Završi kasnije';

  @override
  String get setupUnfinished => 'Podešavanje nije završeno';

  @override
  String get setupContinue => 'Nastavi podešavanje';

  @override
  String get s7Why =>
      'Bez ovoga telefon može posle nekog vremena da zatvori Call Recorder. Pozivi se i dalje snimaju, ali ikona statusa nestaje i aplikacija više ne može da vas upozori kada nešto nije u redu.';

  @override
  String get openAppLaunch => 'Otvori „Pokretanje aplikacija“';

  @override
  String get s7Skip => 'Preskoči ovaj korak';

  @override
  String get stepReopen => 'Uradi ovaj korak sada';

  @override
  String get semSkipped => 'Preskočeno';

  @override
  String get s7Done => 'Telefonu je rečeno da ne zatvara aplikaciju.';

  @override
  String get s7Skipped =>
      'Preskočeno. Ako ikona statusa ikada nestane, vratite se na ovaj korak.';

  @override
  String get s7Waits => 'Da telefon ne zatvara Call Recorder u pozadini.';

  @override
  String get s8Title => 'Transkripti poziva (po želji)';

  @override
  String get s8Text =>
      'Call Recorder može da zapiše šta je rečeno u svakom pozivu. Tada poziv možete da pročitate i da ga pronađete po bilo kojoj reči koja je u njemu izgovorena.';

  @override
  String s8What(int mb) {
    return 'Za to je aplikaciji potreban model govora: jedno preuzimanje, $mb MB.';
  }

  @override
  String s8Model(String name) {
    return 'Model: $name';
  }

  @override
  String get s8Free => 'Besplatno. Bez naloga i bez plaćanja.';

  @override
  String get s8Private =>
      'Privatno. Tekst nastaje na ovom telefonu; ni snimak ni tekst se nikuda ne šalju.';

  @override
  String get s8Optional =>
      'Po želji. Snimanje radi i bez toga, a transkripte možete kasnije da uključite ili isključite u podešavanjima.';

  @override
  String get s8Languages =>
      'Razume srpski, engleski, ruski i druge evropske jezike, a greši najčešće u imenima i brojevima.';

  @override
  String s8Button(int mb) {
    return 'Preuzmi $mb MB';
  }

  @override
  String get s8Skip => 'Ne sada';

  @override
  String get s8Done =>
      'Transkripti su uključeni. Tekst poziva se pojavljuje otprilike minut posle njega.';

  @override
  String get s8Skipped =>
      'Nije preuzeto. To možete uraditi bilo kada: Podešavanja → Transkripti.';

  @override
  String get s8Waits =>
      'Po želji: tekst vaših poziva, napisan na ovom telefonu.';

  @override
  String get s9Title => 'Beleške o pozivima (po želji)';

  @override
  String get s9Text =>
      'Call Recorder može i da pročita svaki transkript i napiše kratke beleške: o čemu je bio poziv, šta vredi zapamtiti, šta treba uraditi i koja pitanja su ostala bez odgovora.';

  @override
  String s9What(int mb) {
    return 'Za to je aplikaciji potreban drugi model, jezički: jedno preuzimanje, $mb MB, najbolje preko Wi-Fi mreže.';
  }

  @override
  String get s9Mistakes =>
      'Može nešto da propusti ili pogrešno razume. Sve što je važno proverite na snimku. Telefon se greje dok radi.';

  @override
  String get s9Done =>
      'Beleške su uključene. Pojavljuju se posle transkripta poziva.';

  @override
  String get s9Skipped =>
      'Nije preuzeto. To možete uraditi bilo kada: Podešavanja → Beleške.';

  @override
  String get s9Waits =>
      'Po želji: tema, činjenice i obaveze iz svakog poziva. Potrebni su transkripti.';

  @override
  String get recordCalls => 'Snimaj pozive';

  @override
  String get recordCallsD => 'Svaki poziv, automatski';

  @override
  String get secCalls => 'Tokom i posle poziva';

  @override
  String get vibrate => 'Vibracija kada snimanje počne';

  @override
  String get vibrateD =>
      'Jedna kratka vibracija kada zvuk poziva počne da stiže';

  @override
  String get badge => 'Oznaka REC na ekranu poziva';

  @override
  String get badgeD => 'Ne prikazuje se dok je telefon zaključan';

  @override
  String get confirmSaved => 'Potvrdi svaki sačuvani poziv';

  @override
  String get confirmSavedD => 'Tiho obaveštenje kada prekinete vezu';

  @override
  String get secAudio => 'Zvuk';

  @override
  String get stereo => 'Odvojeni kanali';

  @override
  String get stereoD => 'Vi u jednom uhu, sagovornik u drugom';

  @override
  String get stereoInfo =>
      'U pozivu su dva glasa: vaš i sagovornikov.\n\nUključeno: svaki glas se čuva odvojeno u istom fajlu. Transkripti su tako bolji: svaki glas se zapisuje posebno, vidi se ko je šta rekao i manje se gubi kada oboje govore. U slušalicama sebe čujete u jednom uhu, a sagovornika u drugom.\n\nIsključeno: oba glasa su pomešana, kao što ih čujete u razgovoru. Fajlovi su upola manji, ali se u transkriptu ne vidi ko je govorio.\n\nAko niste sigurni, ostavite uključeno. Važi od sledećeg poziva.';

  @override
  String infoAbout(String name) {
    return 'Šta je ovo: $name';
  }

  @override
  String get quality => 'Kvalitet';

  @override
  String get qualityInfo =>
      'Koliko detalja zvuka se čuva u fajlu. Što je više detalja, zvuk je jasniji i zauzima više prostora.\n\nNizak: 32 kbit u sekundi za svaki glas, oko 29 MB za sat razgovora.\nStandardan: 64 kbit u sekundi za svaki glas, oko 58 MB za sat.\nVisok: 96 kbit u sekundi za svaki glas, oko 86 MB za sat.\n\nKada su „Odvojeni kanali“ isključeni, fajlovi su upola manji.\n\nAko niste sigurni, ostavite „Standardan“. Zvuk ograničava sama telefonska linija, pa „Visok“ donosi samo malu razliku. Već snimljeni pozivi se ne menjaju.';

  @override
  String get qSmall => 'Nizak';

  @override
  String get qStandard => 'Standardan';

  @override
  String get qHigh => 'Visok';

  @override
  String mbPerMinute(String mb) {
    return 'Oko $mb MB po minutu. Važi od sledećeg poziva.';
  }

  @override
  String get secStorage => 'Čuvanje';

  @override
  String get deleteOld => 'Briši stare snimke';

  @override
  String get deleteOldD => 'Označeni snimci se uvek čuvaju.';

  @override
  String get deleteOldAsk =>
      'Stariji su od roka koji ste izabrali. Sa njima se brišu i transkripti i beleške, i to se ne može poništiti. Ubuduće se snimci te starosti brišu sami.';

  @override
  String get never => 'Nikad';

  @override
  String get after30 => 'Posle 30 dana';

  @override
  String get after90 => 'Posle 90 dana';

  @override
  String get afterYear => 'Posle godinu dana';

  @override
  String get folder => 'Folder';

  @override
  String get backupAll => 'Napravi rezervnu kopiju';

  @override
  String get backupAllD =>
      'Svi snimci, transkripti, beleške i zvezdice u jednom fajlu.';

  @override
  String backupLast(String date) {
    return 'Poslednja kopija: $date.';
  }

  @override
  String get backupNever => 'Kopija još nije napravljena.';

  @override
  String backupRunning(int done, int total) {
    return 'Čuvanje kopije… $done od $total';
  }

  @override
  String backupDone(int n) {
    return 'Kopija je sačuvana. Snimaka u njoj: $n.';
  }

  @override
  String get backupFailed =>
      'Kopija nije sačuvana. Proverite da li ima dovoljno slobodnog prostora i pokušajte ponovo.';

  @override
  String get restore => 'Vrati iz rezervne kopije';

  @override
  String get restoreD =>
      'Dodaje pozive iz fajla kopije na ovaj telefon. Ništa se ne briše.';

  @override
  String restoreRunning(int done) {
    return 'Čitanje kopije… $done';
  }

  @override
  String restoreDone(int added, int skipped) {
    return 'Dodato snimaka: $added. Već na telefonu: $skipped.';
  }

  @override
  String get restoreNotBackup =>
      'Ovaj fajl nije rezervna kopija aplikacije Call Recorder. Ništa nije promenjeno.';

  @override
  String get restoreFailed =>
      'Kopija nije pročitana do kraja. Ono što je dodato pre toga ostaje.';

  @override
  String get secText => 'Transkripti';

  @override
  String get textOn => 'Transkribuj pozive';

  @override
  String get textOnD => 'Na ovom telefonu, posle svakog poziva';

  @override
  String get speechModel => 'Model govora';

  @override
  String speechMissing(int mb) {
    return 'Nije preuzet. $mb MB, jednom.';
  }

  @override
  String speechDownloading(int done, int total) {
    return 'Preuzimanje… $done od $total MB';
  }

  @override
  String get speechChecking => 'Provera fajlova…';

  @override
  String get speechReady => 'Na ovom telefonu. Radi bez interneta.';

  @override
  String get speechFailedNetwork =>
      'Preuzimanje je stalo. Proverite vezu i pokušajte ponovo: nastavlja se odakle je stalo.';

  @override
  String get speechFailedSpace =>
      'Nema dovoljno slobodnog prostora. Model govora zauzima 700 MB.';

  @override
  String get speechFailedDamaged =>
      'Fajl je stigao oštećen i izbrisan je. Pokušajte ponovo.';

  @override
  String get speechUnsupported =>
      'Ovaj telefon ne može da pokrene model govora.';

  @override
  String get speechAskTitle => 'Preuzeti model govora?';

  @override
  String speechAskText(int mb) {
    return 'Transkripti se prave na ovom telefonu i ništa se nikuda ne šalje. Za to se jednom preuzima model govora: $mb MB, najbolje preko Wi-Fi mreže. Razume engleski, srpski i ruski. Pravi greške, i to više kada je veza loša.';
  }

  @override
  String get download => 'Preuzmi';

  @override
  String get speechDeleteTitle => 'Izbrisati model govora?';

  @override
  String get speechDeleteText =>
      'Novi pozivi se neće transkribovati. Transkripti koje već imate ostaju.';

  @override
  String textOlder(int n) {
    return 'Poziva bez transkripta: $n';
  }

  @override
  String get textOlderD => 'Pozivi snimljeni pre uključivanja transkripata';

  @override
  String get textOlderDo => 'Transkribuj';

  @override
  String textWaiting(int n) {
    return 'Transkribovanje je u toku. Preostalo poziva: $n';
  }

  @override
  String textWorking(int percent) {
    return 'Transkribovanje… $percent %';
  }

  @override
  String get textTitle => 'Transkript';

  @override
  String get textNote => 'Transkribovano na ovom telefonu. Moguće su greške.';

  @override
  String get textNone => 'U ovom pozivu nije pronađen govor.';

  @override
  String get textNotYet => 'Ovaj poziv još nema transkript.';

  @override
  String get textFailed => 'Ovaj poziv nije mogao da se transkribuje.';

  @override
  String get textRetry => 'Pokušaj ponovo';

  @override
  String get textDo => 'Transkribuj ovaj poziv';

  @override
  String busyStep(Object n, Object what) {
    return '$n od 2 · $what';
  }

  @override
  String get readyText => 'Transkript je spreman';

  @override
  String get readyBoth => 'Transkript i beleške su spremni';

  @override
  String get textQueued => 'Čeka na red…';

  @override
  String get textOff =>
      'Transkripti još nisu podešeni. Pravi ih na ovom telefonu model govora koji se preuzima jednom.';

  @override
  String get textAgain => 'Transkribuj ponovo';

  @override
  String get textAgainAsk => 'Transkribovati ovaj poziv ponovo?';

  @override
  String get textAgainWarning =>
      'Transkript i beleške ovog poziva se brišu i pišu ponovo. To traje oko jedan minut.';

  @override
  String get textYou => 'Vi';

  @override
  String get textOther => 'Sagovornik';

  @override
  String get textSetUp => 'Podesi transkripte';

  @override
  String get textFollow => 'Na trenutnu rečenicu';

  @override
  String get textCopy => 'Kopiraj transkript';

  @override
  String get textCopied => 'Transkript je kopiran';

  @override
  String get secNotes => 'Beleške';

  @override
  String get notesOn => 'Piši beleške o pozivima';

  @override
  String get notesOnD =>
      'Tema, činjenice, obaveze i otvorena pitanja, na ovom telefonu, posle svakog transkripta';

  @override
  String get notesModel => 'Jezički model';

  @override
  String get notesNeedText =>
      'Beleške se pišu iz transkripata. Za nove pozive uključite i „Transkribuj pozive“.';

  @override
  String get notesUnsupported =>
      'Ovaj telefon ne može da pokrene jezički model. Potrebno mu je najmanje 6 GB memorije.';

  @override
  String get notesFailedSpace =>
      'Nema dovoljno slobodnog prostora. Jezički model zauzima 2,5 GB.';

  @override
  String get notesAskTitle => 'Preuzeti jezički model?';

  @override
  String notesAskText(int mb) {
    return 'Beleške se pišu na ovom telefonu i ništa se nikuda ne šalje. Za to se jednom preuzima jezički model: $mb MB, najbolje preko Wi-Fi mreže. Besplatno je. Može nešto da propusti ili pogrešno razume.';
  }

  @override
  String get notesDeleteTitle => 'Izbrisati jezički model?';

  @override
  String get notesDeleteText =>
      'Novi pozivi neće dobiti beleške. Beleške koje već imate ostaju.';

  @override
  String notesOlder(int n) {
    return 'Transkripata bez beležaka: $n';
  }

  @override
  String get notesOlderD =>
      'Telefon radi punom snagom i greje se. Najbolje je dok se puni.';

  @override
  String get notesDo => 'Napiši beleške';

  @override
  String notesWaiting(int n) {
    return 'Pišu se beleške. Preostalo poziva: $n';
  }

  @override
  String get notesWorking => 'Pišu se beleške…';

  @override
  String get notesTitle => 'Beleške';

  @override
  String get notesFacts => 'Činjenice';

  @override
  String get notesTodo => 'Uraditi';

  @override
  String get notesOpen => 'Ostalo bez odgovora';

  @override
  String get notesNote =>
      'Napisao je jezički model na ovom telefonu. Sve što je važno proverite na snimku.';

  @override
  String get notesNone => 'U ovom pozivu je rečeno premalo za beleške.';

  @override
  String get notesFailed => 'Beleške o ovom pozivu nisu mogle da se napišu.';

  @override
  String get notesSetUp => 'Podesi beleške';

  @override
  String get notesOffer =>
      'Iz ovog transkripta mogu da se napišu tema, činjenice i obaveze.';

  @override
  String get notesCopy => 'Kopiraj beleške';

  @override
  String get notesCopied => 'Beleške su kopirane';

  @override
  String get searchHintText => 'Ime, broj ili reči iz poziva';

  @override
  String backupFileName(String date) {
    return 'Call Recorder kopija $date';
  }

  @override
  String get internalStorage => 'Interna memorija';

  @override
  String get secApp => 'Aplikacija';

  @override
  String get version => 'Verzija';

  @override
  String get updateCheck => 'Proveri ažuriranja';

  @override
  String updateHave(Object version) {
    return 'Verzija $version';
  }

  @override
  String get updateChecking => 'Provera…';

  @override
  String get updateLatest => 'Imate najnoviju verziju';

  @override
  String get updateCant =>
      'Provera trenutno nije moguća. Proverite internet vezu.';

  @override
  String get updateAuto => 'Automatski traži nove verzije';

  @override
  String get updateAutoD =>
      'Pita GitHub, a sa kodom i skladište ažuriranja, kada otvorite aplikaciju. O vama i vašim pozivima se ništa ne šalje';

  @override
  String get updateCode => 'Kôd za ažuriranja';

  @override
  String get updateCodeNone =>
      'Nije unet. Ažuriranja će uskoro stizati samo sa njim';

  @override
  String get updateCodeOn => 'Unet. Ažuriranja stižu sa njim';

  @override
  String get updateCodeOld => 'Ovaj kôd više ne važi. Zatražite novi';

  @override
  String get updateCodeAsk =>
      'Unesite kôd koji vam je poslala osoba od koje ste dobili aplikaciju. Ažuriranja će uskoro stizati samo sa njim.';

  @override
  String get updateCodeSave => 'Sačuvaj';

  @override
  String get updateCodeShape => 'Kôd ima 16 slova i cifara';

  @override
  String get updateCodeWrong =>
      'Ovaj kôd ne odgovara. Proverite ga sa osobom od koje ste dobili aplikaciju';

  @override
  String get updateCodeOffline => 'Nema veze. Pokušajte ponovo';

  @override
  String get updateCodeAccepted => 'Kôd je prihvaćen';

  @override
  String get updateCodeHint =>
      'Unesite kôd za ažuriranja da biste i dalje dobijali ažuriranja';

  @override
  String get updateCodeEnter => 'Unesi kôd';

  @override
  String get updateTitle => 'Ažurirati Call Recorder?';

  @override
  String get updatingTitle => 'Ažuriranje aplikacije Call Recorder';

  @override
  String updateText(Object next, Object now) {
    return 'Dostupna je verzija $next. Imate $now. Snimci i podešavanja ostaju.';
  }

  @override
  String get updateNews => 'Šta je novo';

  @override
  String get updateYes => 'Ažuriraj';

  @override
  String get updateNo => 'Ne sada';

  @override
  String updateBytes(Object done, Object total) {
    return '$done od $total MB';
  }

  @override
  String get updateWaiting =>
      'Čeka se da se završi poziv ili njegov transkript…';

  @override
  String get updateInstalling =>
      'Ako Android pita, potvrdite ažuriranje. Call Recorder se zatvara dok se ažurira. Ako se ne otvori sam, otvorite ga.';

  @override
  String get updateFailed =>
      'Ažuriranje nije uspelo. Ništa se nije promenilo, a Call Recorder će ga sutra ponovo ponuditi.';

  @override
  String get actionDebugging => 'Uključi bežično otklanjanje grešaka';

  @override
  String get actionPairAgain => 'Upari ponovo';

  @override
  String get actionOpenSetup => 'Otvori podešavanje';

  @override
  String get cardSetupTitle => 'Podesite snimanje';

  @override
  String get notifTitle => 'Prvo dozvolite obaveštenja';

  @override
  String get notifText =>
      'Dok ste u podešavanjima telefona, Call Recorder u obaveštenju prikazuje šta treba dodirnuti. I kôd za uparivanje se unosi u obaveštenje.';

  @override
  String get whatChanges => 'Šta ovo menja na telefonu?';

  @override
  String get whatChangesText =>
      'Podešavanje uključuje dva podešavanja telefona: „Opcije za programere“ i u njima „Bežično otklanjanje grešaka“. Call Recorder se povezuje sa njima iz samog telefona da bi pokrenuo snimanje i daje sebi potrebne dozvole, i za instaliranje svojih ažuriranja. Da sve vratite, deinstalirajte Call Recorder, isključite „Opcije za programere“ u podešavanjima telefona i restartujte telefon.';

  @override
  String get s6Waiting => 'Čeka se prvi poziv…';

  @override
  String get s6Done => 'Prvi poziv je snimljen.';

  @override
  String get s6Skipped => 'Preskočeno.';

  @override
  String get s6Skip => 'Preskoči probni poziv';

  @override
  String get s6Waits =>
      'Jedan poziv pokazuje da li snimanje radi na ovom telefonu.';

  @override
  String get doneTitle => 'Snimanje je uključeno';

  @override
  String get doneText => 'Od sada se svaki poziv snima automatski.';

  @override
  String get keepDone => 'Ovo je urađeno';

  @override
  String get stepsDone => 'Podešavanje po koracima';

  @override
  String selectedCount(int n) {
    return 'Izabrano: $n';
  }

  @override
  String deleteManyTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Izbrisati $n snimaka?',
      few: 'Izbrisati $n snimka?',
      one: 'Izbrisati $n snimak?',
    );
    return '$_temp0';
  }

  @override
  String get permsAllOk => 'Svih pet dozvola je odobreno';

  @override
  String get permsAllOkD =>
      'Obaveštenja, pristup datotekama, evidencija poziva, prikaz preko drugih aplikacija, baterija.';

  @override
  String get permsShow => 'Prikaži';

  @override
  String get undoSetup => 'Poništi podešavanje';

  @override
  String get undoSetupD => 'Kako sve ponovo isključiti';

  @override
  String get undoText =>
      'Da poništite podešavanje, deinstalirajte Call Recorder, isključite „Opcije za programere“ u podešavanjima telefona i restartujte telefon. Da samo pauzirate snimanje, isključite „Snimaj pozive“ na vrhu ove stranice.';
}
