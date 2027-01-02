#!/usr/bin/env python3
"""The texts of the screens, in one table: key -> (English, Russian, Serbian).

Run `python3 tool/texts.py` in app/ after a change; it writes lib/l10n/app_*.arb.
The names of Android settings are written the way a phone in that language shows them
(checked against Android 15: "Отладка по Wi-Fi", "Bežično otklanjanje grešaka", ...).
Serbian is in Latin script. "Call Recorder" is the app's name and is not translated.
"""
import json
import os

T = {
    # ---- shared ----
    'cancel': ('Cancel', 'Отмена', 'Otkaži'),
    'delete': ('Delete', 'Удалить', 'Izbriši'),
    'allow': ('Allow', 'Разрешить', 'Dozvoli'),
    'close': ('Close', 'Закрыть', 'Zatvori'),
    'starting': ('Starting…', 'Запуск…', 'Pokretanje…'),
    'settings': ('Settings', 'Настройки', 'Podešavanja'),
    'language': ('Language', 'Язык', 'Jezik'),
    'languageSystem': ('Same as the phone', 'Как в телефоне', 'Kao na telefonu'),
    'openAppSettings': ('Open the app settings', 'Открыть настройки приложения', 'Otvori podešavanja aplikacije'),

    # ---- the list of recordings ----
    'openFailed': ('Could not open this recording', 'Не удалось открыть эту запись', 'Otvaranje snimka nije uspelo'),
    'deleteTitle': ('Delete recording?', 'Удалить запись?', 'Izbrisati snimak?'),
    'deleteFinal': (
        'This cannot be undone.',
        'Это нельзя отменить.',
        'To se ne može poništiti.'),
    'deleteWithText': (
        'The transcript and the notes are deleted too. This cannot be undone.',
        'Расшифровка и заметки тоже удалятся. Это нельзя отменить.',
        'Brišu se i transkript i beleške. To se ne može poništiti.'),
    'deleteFailed': (
        'Not deleted. The phone did not allow it.',
        'Не удалено: телефон не разрешил.',
        'Nije izbrisano. Telefon to nije dozvolio.'),
    'copied': ('Copied {number}', 'Скопировано: {number}', 'Kopirano: {number}'),
    'searchHint': ('Name or number', 'Имя или номер', 'Ime ili broj'),
    'filterAll': ('All', 'Все', 'Svi'),
    # Three buttons share one row, so these are short: the full Russian words do not fit a narrow phone.
    'filterIncoming': ('Incoming', 'Вход.', 'Dolazni'),
    'filterOutgoing': ('Outgoing', 'Исход.', 'Odlazni'),
    'showAll': ('Show all', 'Показать все', 'Prikaži sve'),
    'showStarred': ('Show starred only', 'Показать только отмеченные', 'Prikaži samo označene'),
    'search': ('Search', 'Поиск', 'Pretraga'),
    'searchClose': (
        'Close the search',
        'Закрыть поиск',
        'Zatvori pretragu'),
    'searchClear': (
        'Clear',
        'Очистить',
        'Obriši'),
    'emptyIncoming': ('No incoming calls here', 'Входящих звонков нет', 'Nema dolaznih poziva'),
    'emptyOutgoing': ('No outgoing calls here', 'Исходящих звонков нет', 'Nema odlaznih poziva'),
    'emptyNoMatch': ('Nothing matches', 'Ничего не найдено', 'Nema rezultata'),
    'emptyNone': ('No recordings yet', 'Записей пока нет', 'Još nema snimaka'),
    'emptyDirectionHint': (
        'A recording whose direction is not known is only under All.',
        'Запись, у которой направление неизвестно, показана только во вкладке «Все».',
        'Snimak čiji smer nije poznat prikazan je samo pod „Svi“.'),
    'emptyNoMatchHint': ('Try a different name or number.', 'Попробуйте другое имя или номер.', 'Probajte drugo ime ili broj.'),
    'emptyNoMatchHintText': (
        'Try another name, number or word from the call.',
        'Попробуйте другое имя, номер или слово из разговора.',
        'Probajte drugo ime, broj ili reč iz razgovora.'),
    'emptyStarred': (
        'No starred recordings',
        'Отмеченных записей нет',
        'Nema označenih snimaka'),
    'emptyStarredHint': (
        'Star a recording in its ⋮ menu and you find it here.',
        'Отметьте запись в её меню ⋮, и она появится здесь.',
        'Označite snimak u njegovom meniju ⋮ i naći ćete ga ovde.'),
    'emptyNoAccessHint': (
        'Allow file access on the Status page so that the recordings can be shown here.',
        'Разрешите доступ к файлам на странице «Состояние», чтобы здесь показывались записи.',
        'Dozvolite pristup datotekama na stranici „Stanje“ da bi se snimci ovde prikazivali.'),
    'emptySetupHint': (
        'Finish the setup first. After that every call appears here.',
        'Сначала завершите настройку. После этого здесь будет появляться каждый звонок.',
        'Prvo završite podešavanje. Posle toga se svaki poziv pojavljuje ovde.'),
    'emptyHint': (
        'Your calls appear here after you hang up.',
        'Звонки появляются здесь после завершения разговора.',
        'Pozivi se pojavljuju ovde kada prekinete vezu.'),
    'unknownNumber': ('Unknown number', 'Неизвестный номер', 'Nepoznat broj'),
    'menuStar': ('Star', 'Отметить', 'Označi'),
    'menuUnstar': ('Remove star', 'Снять отметку', 'Ukloni oznaku'),
    # What a screen reader says for things that are shown as an icon only.
    'play': ('Play', 'Воспроизвести', 'Pusti'),
    'pause': ('Pause', 'Пауза', 'Pauza'),
    'playbackSpeed': ('Playback speed', 'Скорость воспроизведения', 'Brzina reprodukcije'),
    'semDone': ('Done', 'Выполнено', 'Urađeno'),
    'semOk': ('In order', 'В порядке', 'U redu'),
    'semProblem': ('Problem', 'Проблема', 'Problem'),
    'semWaits': (
        'Waiting',
        'Ожидает',
        'Čeka'),
    'semIncoming': ('Incoming call', 'Входящий звонок', 'Dolazni poziv'),
    'semOutgoing': ('Outgoing call', 'Исходящий звонок', 'Odlazni poziv'),
    'semStarred': ('Starred', 'Отмечено', 'Označeno'),
    'semSelect': (
        'Select',
        'Выбрать',
        'Izaberi'),
    'menuCall': ('Call', 'Позвонить', 'Pozovi'),
    'dialFailed': (
        'No phone app was found on this phone.',
        'На этом телефоне не найдено приложение для звонков.',
        'Na ovom telefonu nije pronađena aplikacija za pozive.'),
    'menuCopy': ('Copy number', 'Скопировать номер', 'Kopiraj broj'),
    'menuShare': ('Share', 'Поделиться', 'Podeli'),
    'back10': ('Back 10 seconds', 'Назад на 10 секунд', 'Nazad 10 sekundi'),
    'forward10': ('Forward 10 seconds', 'Вперёд на 10 секунд', 'Napred 10 sekundi'),
    'today': ('Today', 'Сегодня', 'Danas'),
    'yesterday': ('Yesterday', 'Вчера', 'Juče'),

    # ---- the status icon and panel ----
    'tipReady': ('Ready to record', 'Готово к записи', 'Spremno za snimanje'),
    'tipReadyUnfinished': (
        'Ready to record · permissions are missing',
        'Готово к записи · выданы не все разрешения',
        'Spremno za snimanje · nedostaju dozvole'),
    'tipRecording': ('Recording this call', 'Идёт запись звонка', 'Ovaj poziv se snima'),
    'tipStarting': ('Recorder is starting', 'Запись запускается', 'Snimanje se pokreće'),
    'tipOff': ('Recording is off', 'Запись выключена', 'Snimanje je isključeno'),
    'tipProblem': ('Not recording', 'Запись не идёт', 'Ne snima se'),
    'cardOffDetail': ('Calls are not being recorded.', 'Звонки не записываются.', 'Pozivi se ne snimaju.'),
    'turnOn': ('Turn on', 'Включить', 'Uključi'),
    'cardRecording': ('Recording', 'Идёт запись', 'Snimanje'),
    'cardBothSides': ('Both sides are being captured.', 'Записываются оба собеседника.', 'Snimaju se oba sagovornika.'),
    'cardAudioArriving': ('Audio is arriving from the call.', 'Звук звонка поступает.', 'Zvuk poziva stiže.'),
    'cardStartingTitle': ('Starting to record…', 'Запись начинается…', 'Snimanje počinje…'),
    'cardStartingDetail': ('Waiting for audio from the call.', 'Ожидание звука звонка.', 'Čeka se zvuk poziva.'),
    'cardCallNotRecorded': ('This call is NOT being recorded', 'Этот звонок НЕ записывается', 'Ovaj poziv se NE snima'),
    'cardNoAudio': ('No audio is arriving from the call.', 'Звук звонка не поступает.', 'Zvuk poziva ne stiže.'),
    'cardReadyDetail': ('Every call is recorded automatically.', 'Каждый звонок записывается автоматически.', 'Svaki poziv se snima automatski.'),
    'actionSetUp': ('Start the setup', 'Начать настройку', 'Započni podešavanje'),
    'actionDetails': ('See what is wrong', 'Посмотреть, что не так', 'Pogledaj šta nije u redu'),
    'permsLeft': (
        '{n, plural, =1{1 permission is still missing} other{{n} permissions are still missing}}',
        '{n, plural, one{Не выдано {n} разрешение} few{Не выдано {n} разрешения} many{Не выдано {n} разрешений} other{Не выдано {n} разрешения}}',
        '{n, plural, one{Nedostaje {n} dozvola} few{Nedostaju {n} dozvole} other{Nedostaje {n} dozvola}}'),

    # ---- the Status page ----
    'statusTitle': ('Status', 'Состояние', 'Stanje'),
    'testOk': (
        'Call audio is available. The next call will be recorded.',
        'Звук звонка доступен. Следующий звонок будет записан.',
        'Zvuk poziva je dostupan. Sledeći poziv će biti snimljen.'),
    'testFailed': ('The test failed: {detail}', 'Проверка не прошла: {detail}', 'Provera nije uspela: {detail}'),
    'sectionRecording': ('Recording', 'Запись', 'Snimanje'),
    'itemSetup': ('One-time setup', 'Первая настройка', 'Početno podešavanje'),
    'itemSetupOk': (
        'Done. Call Recorder starts the recorder by itself.',
        'Выполнена. Call Recorder сам запускает запись.',
        'Završeno. Call Recorder sam pokreće snimanje.'),
    'itemSetupNo': (
        'Needed once, to get access to call audio.',
        'Нужна один раз, чтобы получить доступ к звуку звонка.',
        'Potrebno jednom, da bi se dobio pristup zvuku poziva.'),
    'itemRecorder': ('Recorder running', 'Запись запущена', 'Snimanje je pokrenuto'),
    'itemRecorderWaits': (
        'Starts as soon as the setup is done.',
        'Запустится, как только настройка будет завершена.',
        'Pokreće se čim se podešavanje završi.'),
    'itemAudio': ('Call audio available', 'Звук звонка доступен', 'Zvuk poziva je dostupan'),
    'itemAudioOk': (
        'Checked automatically every few minutes.',
        'Проверяется автоматически каждые несколько минут.',
        'Proverava se automatski svakih nekoliko minuta.'),
    'itemAudioNo': ('Not checked yet.', 'Ещё не проверялся.', 'Još nije provereno.'),
    'testButton': ('Test call audio now', 'Проверить звук звонка сейчас', 'Proveri zvuk poziva sada'),
    'testWaits': (
        'Possible as soon as the recorder is running.',
        'Можно будет, когда запись запустится.',
        'Moguće čim se snimanje pokrene.'),
    'sectionPermissions': ('Permissions', 'Разрешения', 'Dozvole'),
    'permNotifications': ('Notifications', 'Уведомления', 'Obaveštenja'),
    'permNotificationsD': (
        'The status icon and the warning when a call is not recorded.',
        'Значок состояния и предупреждение, когда звонок не записывается.',
        'Ikona stanja i upozorenje kada se poziv ne snima.'),
    'permFiles': ('File access', 'Доступ к файлам', 'Pristup datotekama'),
    'permFilesD': (
        'Needed to list and play the recordings.',
        'Нужен, чтобы показывать и воспроизводить записи.',
        'Potreban za prikaz i puštanje snimaka.'),
    'permCallLog': ('Call log', 'Журнал звонков', 'Evidencija poziva'),
    'permCallLogD': ('Shows who each call was with.', 'Показывает, с кем был каждый звонок.', 'Prikazuje sa kim je bio svaki poziv.'),
    'permOverlay': ('Display over other apps', 'Поверх других приложений', 'Prikaz preko drugih aplikacija'),
    'permOverlayD': ('The REC badge on the call screen.', 'Значок REC на экране звонка.', 'Oznaka REC na ekranu poziva.'),
    'permBattery': ('No battery restrictions', 'Без ограничений батареи', 'Bez ograničenja baterije'),
    'permBatteryD': (
        'Keeps the status and the warnings alive in the background.',
        'Чтобы значок состояния и предупреждения работали в фоне.',
        'Da bi stanje i upozorenja radili u pozadini.'),
    'restrictedHint': (
        'If a switch is greyed out and the phone says “Controlled by Restricted Setting”: open the app settings with the '
        'button below, tap ⋮ in the top-right corner and choose “Allow restricted settings”. Then tap “Allow” here again.',
        'Если переключатель серый и телефон пишет «Контролируется настройками с ограниченным доступом»: откройте настройки '
        'приложения кнопкой ниже, нажмите ⋮ в правом верхнем углу и выберите «Разрешить доступ к настройкам». '
        'Затем снова нажмите здесь «Разрешить».',
        'Ako je prekidač siv i telefon javlja „Kontrolišu ograničena podešavanja“: otvorite podešavanja aplikacije dugmetom '
        'ispod, dodirnite ⋮ u gornjem desnom uglu i izaberite „Dozvolite ograničena podešavanja“. '
        'Zatim ovde ponovo dodirnite „Dozvoli“.'),
    'statusFooter': (
        'After the phone restarts, the recorder starts again by itself as soon as the phone is unlocked and on Wi-Fi. '
        'You get a warning notification whenever calls are not being recorded.',
        'После перезагрузки телефона запись запускается сама, как только телефон разблокирован и подключён к Wi-Fi. '
        'Если звонки не записываются, вы получите уведомление с предупреждением.',
        'Posle restartovanja telefona snimanje se samo pokreće čim se telefon otključa i poveže na Wi-Fi. '
        'Kada se pozivi ne snimaju, dobijate obaveštenje sa upozorenjem.'),
    'setupGuide': ('Setup guide', 'Инструкция по настройке', 'Uputstvo za podešavanje'),
    'setupGuideD': (
        'The steps of the setup and what to do after it',
        'Шаги настройки и что делать после неё',
        'Koraci podešavanja i šta uraditi posle'),

    # ---- the Setup page ----
    'setupTitle': ('Setup', 'Настройка', 'Podešavanje'),
    'setupLead': (
        'One setup, about five minutes, no computer. After it every call is recorded by itself.',
        'Одна настройка, около пяти минут, без компьютера. После неё каждый звонок записывается сам.',
        'Jedno podešavanje, oko pet minuta, bez računara. Posle njega se svaki poziv snima sam.'),
    'setupIntro': (
        'Android gives call audio only to its own debugging tools, and the setup connects Call Recorder to them. Some phone makers block this: the test call at the end shows whether it works on your phone.',
        'Android отдаёт звук звонка только своим средствам отладки, и настройка подключает к ним Call Recorder. Некоторые производители блокируют этот способ: пробный звонок в конце покажет, работает ли он на вашем телефоне.',
        'Android daje zvuk poziva samo svojim alatima za otklanjanje grešaka, a podešavanje povezuje Call Recorder sa njima. Neki proizvođači blokiraju ovaj način: probni poziv na kraju pokazuje da li radi na vašem telefonu.'),
    'setupIntroDone': (
        'After a restart of the phone Call Recorder reconnects by itself, once the phone is unlocked and on Wi-Fi.',
        'После перезагрузки телефона Call Recorder подключается сам, как только телефон разблокирован и подключён к Wi-Fi.',
        'Posle restartovanja telefona Call Recorder se sam povezuje čim se telefon otključa i poveže na Wi-Fi.'),
    'legalNote': (
        'In many places it is illegal to record a call without telling the other person. Check the law where you live.',
        'Во многих странах нельзя записывать разговор, не предупредив собеседника. Проверьте закон там, где вы живёте.',
        'U mnogim zemljama je zabranjeno snimati razgovor bez znanja sagovornika. Proverite zakon tamo gde živite.'),
    'namesDiffer': (
        'The names of these settings can differ a little from phone to phone.',
        'На разных телефонах названия этих настроек могут немного отличаться.',
        'Nazivi ovih podešavanja mogu se malo razlikovati od telefona do telefona.'),
    # Only what the user does is counted: the recorder starts by itself, and the two models are optional.
    'stepOf': ('Step {n} of {total}', 'Шаг {n} из {total}', 'Korak {n} od {total}'),
    'stepAuto': ('The phone does this by itself', 'Телефон делает это сам', 'Telefon ovo radi sam'),
    'stepOptional': ('Optional', 'По желанию', 'Po želji'),

    's1Title': ('Turn on Developer options', 'Включите раздел «Для разработчиков»', 'Uključite opcije za programere'),
    's1a': (
        'Tap the button below. The “About phone” page of the phone settings opens.',
        'Нажмите кнопку ниже. Откроется страница «О телефоне» в настройках телефона.',
        'Dodirnite dugme ispod. Otvoriće se stranica „O telefonu“ u podešavanjima telefona.'),
    's1b': (
        'Find “Build number” and tap it seven times, until the phone says “You are now a developer!”. '
        'The phone may ask for your PIN.',
        'Найдите строку «Номер сборки» и нажмите на неё семь раз, пока телефон не напишет «Вы стали разработчиком!». '
        'Телефон может спросить PIN-код.',
        'Pronađite „Broj verzije“ i dodirnite ga sedam puta, dok telefon ne napiše „Postali ste programer!“. '
        'Telefon može da zatraži PIN.'),
    's1c': (
        'Come back to this page with the Back button.',
        'Вернитесь на эту страницу кнопкой «Назад».',
        'Vratite se na ovu stranicu dugmetom „Nazad“.'),
    's1Hint': (
        'On some phones “Build number” is one level deeper, under “Software information”. '
        'On Xiaomi, Redmi and POCO phones tap “OS version” (or “MIUI version”) seven times instead.',
        'На некоторых телефонах «Номер сборки» находится на уровень глубже, в разделе «Сведения о ПО». '
        'На телефонах Xiaomi, Redmi и POCO вместо этого нажмите семь раз на «Версия ОС» (или «Версия MIUI»).',
        'Na nekim telefonima „Broj verzije“ je jedan nivo dublje, u odeljku „Informacije o softveru“. '
        'Na telefonima Xiaomi, Redmi i POCO umesto toga dodirnite sedam puta „OS verzija“ (ili „MIUI verzija“).'),
    's1Button': ('Open About phone', 'Открыть «О телефоне»', 'Otvori „O telefonu“'),

    's2Title': ('Connect to Wi-Fi', 'Подключитесь к Wi-Fi', 'Povežite se na Wi-Fi'),
    's2Text': (
        'The setup works only while the phone is on Wi-Fi. Any Wi-Fi network will do. Mobile data is not enough.',
        'Настройка работает, только пока телефон подключён к Wi-Fi. Подойдёт любая сеть Wi-Fi. '
        'Мобильного интернета недостаточно.',
        'Podešavanje radi samo dok je telefon povezan na Wi-Fi. Može bilo koja Wi-Fi mreža. Mobilni internet nije dovoljan.'),
    's2Button': ('Open Wi-Fi settings', 'Открыть настройки Wi-Fi', 'Otvori Wi-Fi podešavanja'),

    's3Title': ('Turn on Wireless debugging', 'Включите отладку по Wi-Fi', 'Uključite bežično otklanjanje grešaka'),
    's3a': (
        'Tap the button below. “Developer options” opens.',
        'Нажмите кнопку ниже. Откроется раздел «Для разработчиков».',
        'Dodirnite dugme ispod. Otvoriće se „Opcije za programere“.'),
    's3b': (
        'Find “Wireless debugging” and turn its switch on. If the list does not jump to it by itself, scroll down: '
        'it is in the “Debugging” part, right below “USB debugging”.',
        'Найдите строку «Отладка по Wi-Fi» и включите переключатель. Если список сам не перешёл к ней, прокрутите '
        'вниз: она находится в группе «Отладка», сразу под строкой «Отладка по USB». На некоторых телефонах она '
        'называется «Беспроводная отладка».',
        'Pronađite stavku „Bežično otklanjanje grešaka“ i uključite prekidač. Ako lista sama ne pređe na nju, '
        'pomerite je nadole: stavka je u delu „Otklanjanje grešaka“, odmah ispod stavke „Otklanjanje USB grešaka“.'),
    's3c': (
        'If the phone asks “Allow wireless debugging on this network?”, tick “Always allow on this network” '
        'and then tap “Allow”.',
        'Если телефон спросит «Разрешить отладку по Wi-Fi в этой сети?», поставьте галочку «Всегда разрешать '
        'отладку в этой сети» и нажмите «Разрешить».',
        'Ako telefon pita „Želite da dozvolite bežično otklanjanje grešaka na ovoj mreži?“, označite „Uvek dozvoli '
        'na ovoj mreži“ i dodirnite „Dozvoli“.'),
    's3Button': ('Open Developer options', 'Открыть «Для разработчиков»', 'Otvori „Opcije za programere“'),
    's3CanToggle': (
        'It is off now. Call Recorder can turn it on by itself.',
        'Сейчас она выключена. Call Recorder может включить её сам.',
        'Trenutno je isključeno. Call Recorder može sam da ga uključi.'),
    's3Unknown': (
        'This phone does not tell Call Recorder whether the switch is on. When you have turned it on, '
        'tap “It is on, continue”.',
        'Этот телефон не сообщает приложению, включён ли переключатель. Когда включите его, '
        'нажмите «Включено, продолжить».',
        'Ovaj telefon ne javlja aplikaciji da li je prekidač uključen. Kada ga uključite, '
        'dodirnite „Uključeno je, nastavi“.'),
    's3Confirm': ('It is on, continue', 'Включено, продолжить', 'Uključeno je, nastavi'),

    's4Title': ('Pair Call Recorder with the phone', 'Подключите Call Recorder к телефону', 'Uparite Call Recorder sa telefonom'),
    's4Done': ('The phone trusts Call Recorder.', 'Телефон доверяет Call Recorder.', 'Telefon veruje aplikaciji Call Recorder.'),
    's4Text': (
        'The phone will show a six-digit code. You type it into a Call Recorder notification, because the code disappears when you leave its screen.',
        'Телефон покажет код из шести цифр. Он вводится в уведомлении Call Recorder, потому что код исчезает, если уйти с его экрана.',
        'Telefon će prikazati šestocifreni kôd. Unosi se u obaveštenje aplikacije Call Recorder, jer kôd nestaje kada napustite njegov ekran.'),
    's4Button': ('Start pairing', 'Начать подключение', 'Započni uparivanje'),
    's4a': (
        'Tap the button under this list. “Developer options” opens.',
        'Нажмите кнопку под этим списком. Откроется раздел «Для разработчиков».',
        'Dodirnite dugme ispod ove liste. Otvoriće se „Opcije za programere“.'),
    's4b': (
        'Find “Wireless debugging” again and tap these words. Tap the text, not the switch.',
        'Снова найдите строку «Отладка по Wi-Fi» и нажмите на эти слова. Нужно нажать на текст, '
        'а не на переключатель.',
        'Ponovo pronađite stavku „Bežično otklanjanje grešaka“ i dodirnite te reči. Treba dodirnuti tekst, '
        'a ne prekidač.'),
    's4c': (
        'Tap “Pair device with pairing code”. A six-digit code appears. Stay on that screen.',
        'Нажмите «Подключить устройство с помощью кода подключения». Появится код из шести цифр. '
        'Оставайтесь на этом экране.',
        'Dodirnite „Uparite uređaj pomoću koda za uparivanje“. Pojaviće se šestocifreni kôd. Ostanite na tom ekranu.'),
    's4d': (
        'Pull the notifications down from the top of the screen. In the Call Recorder notification tap “Enter code”, type the six digits and send. If the keyboard shows no digits, switch it with the “123” or “?123” key.',
        'Потяните шторку уведомлений вниз от верхнего края экрана. В уведомлении Call Recorder нажмите «Ввести код», введите шесть цифр и отправьте. Если на клавиатуре нет цифр, переключите её клавишей «123» или «?123».',
        'Povucite obaveštenja nadole sa vrha ekrana. U obaveštenju aplikacije Call Recorder dodirnite „Unesi kôd“, unesite šest cifara i pošaljite. Ako na tastaturi nema cifara, prebacite je tasterom „123“ ili „?123“.'),
    'pairWaiting': ('Waiting for the code screen…', 'Ожидание экрана с кодом…', 'Čeka se ekran sa kodom…'),
    'pairFound': (
        'The code screen is open. Type the code into the notification.',
        'Экран с кодом открыт. Введите код в уведомлении.',
        'Ekran sa kodom je otvoren. Unesite kôd u obaveštenje.'),
    'pairBusy': ('Pairing…', 'Подключение…', 'Uparivanje…'),
    'notifOff': (
        'Notifications are off, so the notification for the code cannot appear.',
        'Уведомления выключены, поэтому уведомление для ввода кода не появится.',
        'Obaveštenja su isključena, pa obaveštenje za unos koda ne može da se pojavi.'),
    'typeHere': (
        'No notification? Type the code here',
        'Уведомление не появилось? Ввести код здесь',
        'Obaveštenje se nije pojavilo? Unesite kôd ovde'),
    'typeHide': ('Hide', 'Скрыть', 'Sakrij'),
    'typeHereHint': (
        'The code disappears when you leave its screen, so this works only with Settings and Call Recorder '
        'side by side in split screen.',
        'Код исчезает, если уйти с его экрана, поэтому это работает, только когда «Настройки» и Call Recorder '
        'открыты рядом в режиме разделения экрана.',
        'Kôd nestaje kada napustite njegov ekran, pa ovo radi samo kada su Podešavanja i Call Recorder otvoreni '
        'jedno pored drugog na podeljenom ekranu.'),
    'pairingCode': ('Pairing code', 'Код подключения', 'Kôd za uparivanje'),
    'port': ('Port', 'Порт', 'Port'),
    'portHelp': ('The number after the colon', 'Число после двоеточия', 'Broj posle dve tačke'),
    'pair': ('Pair', 'Подключить', 'Upari'),

    's5Title': ('The recorder starts', 'Запуск записи', 'Pokretanje snimanja'),
    's5Done': (
        'It runs on its own, even when this app is closed.',
        'Запись работает сама, даже когда это приложение закрыто.',
        'Snimanje radi samo, čak i kada je ova aplikacija zatvorena.'),
    's5Waits': (
        'It starts by itself right after pairing. There is nothing to do here.',
        'Запускается сама сразу после подключения. Здесь ничего делать не нужно.',
        'Pokreće se samo odmah posle uparivanja. Ovde ne treba ništa raditi.'),
    's5Button': ('Start again', 'Запустить ещё раз', 'Pokreni ponovo'),

    'nextTitle': ('One thing left', 'Осталось одно', 'Ostala je još jedna stvar'),
    'nextTestTitle': ('Make a test call', 'Сделайте пробный звонок', 'Obavite probni poziv'),
    'nextTestText': (
        'Call any number and talk for about 20 seconds. One short vibration at the start means that the recording '
        'has begun. After you hang up, the call appears in the list. Play it and check that both voices are clear. '
        'If the other person is silent or very faint, this phone blocks the method and the app will not work on it.',
        'Позвоните на любой номер и поговорите секунд двадцать. Одна короткая вибрация в начале означает, что запись '
        'началась. После завершения звонок появится в списке. Прослушайте его и проверьте, что хорошо слышно обоих '
        'собеседников. Если собеседника не слышно или слышно очень тихо, этот телефон блокирует такой способ, '
        'и приложение на нём работать не будет.',
        'Pozovite bilo koji broj i razgovarajte oko 20 sekundi. Jedna kratka vibracija na početku znači da je snimanje '
        'počelo. Kada prekinete vezu, poziv se pojavljuje na listi. Pustite ga i proverite da li se oba glasa jasno '
        'čuju. Ako se sagovornik ne čuje ili se čuje veoma tiho, ovaj telefon blokira ovaj način i aplikacija na '
        'njemu neće raditi.'),
    'nextKeepTitle': (
        'Stop the phone from closing the app',
        'Не дайте телефону закрывать приложение',
        'Sprečite telefon da zatvara aplikaciju'),
    'keepHonor': (
        'Honor and Huawei phones close apps that run in the background. Tap the button below: the list '
        '“App launch” opens. Find Call Recorder in it, turn off “Manage automatically”, then turn on '
        '“Auto-launch”, “Secondary launch” and “Run in background”. If another page opens, the list is in '
        'Settings → Apps → App launch.',
        'Телефоны Honor и Huawei закрывают приложения, работающие в фоне. Нажмите кнопку ниже: откроется '
        'список «Запуск приложений». Найдите в нём Call Recorder, выключите «Автоматическое управление», '
        'затем включите «Автозапуск», «Косвенный запуск» и «Работа в фоновом режиме». Если откроется другая '
        'страница, этот список находится в Настройки → Приложения → Запуск приложений.',
        'Telefoni Honor i Huawei zatvaraju aplikacije koje rade u pozadini. Dodirnite dugme ispod: otvara se '
        'lista „Pokretanje aplikacija“. Pronađite u njoj Call Recorder, isključite automatsko upravljanje, '
        'zatim uključite automatsko pokretanje, sekundarno pokretanje i rad u pozadini. Ako se otvori druga '
        'stranica, lista je u Podešavanja → Aplikacije → Pokretanje aplikacija.'),
    'keepXiaomi': (
        'Xiaomi phones close apps that run in the background. Tap the button below, turn on “Autostart”, '
        'then open “Battery saver” and choose “No restrictions”.',
        'Телефоны Xiaomi закрывают приложения, работающие в фоне. Нажмите кнопку ниже, включите «Автозапуск», '
        'затем откройте «Контроль активности» и выберите «Нет ограничений».',
        'Telefoni Xiaomi zatvaraju aplikacije koje rade u pozadini. Dodirnite dugme ispod, uključite „Automatsko '
        'pokretanje“, zatim otvorite „Ušteda baterije“ i izaberite „Nema ograničenja“.'),
    'keepSamsung': (
        'Samsung phones put apps that run in the background to sleep. Tap the button below, open “Battery” '
        'and choose “Unrestricted”.',
        'Телефоны Samsung усыпляют приложения, работающие в фоне. Нажмите кнопку ниже, откройте «Батарея» '
        'и выберите вариант без ограничений.',
        'Telefoni Samsung uspavljuju aplikacije koje rade u pozadini. Dodirnite dugme ispod, otvorite „Baterija“ '
        'i izaberite opciju bez ograničenja.'),
    'keepOther': (
        'Some phones close apps that run in the background. Tap the button below, open the battery settings of '
        'the app and choose “Unrestricted”. If the phone has an “Autostart” switch for apps, turn it on for '
        'Call Recorder.',
        'Некоторые телефоны закрывают приложения, работающие в фоне. Нажмите кнопку ниже, откройте настройки '
        'батареи для приложения и выберите «Без ограничений». Если в телефоне есть переключатель «Автозапуск» '
        'для приложений, включите его для Call Recorder.',
        'Neki telefoni zatvaraju aplikacije koje rade u pozadini. Dodirnite dugme ispod, otvorite podešavanja '
        'baterije za aplikaciju i izaberite „Neograničeno“. Ako telefon ima prekidač za automatsko pokretanje '
        'aplikacija, uključite ga za Call Recorder.'),
    'toRecordings': ('Go to the recordings', 'Перейти к записям', 'Idi na snimke'),

    # ---- the end of the setup: two steps after recording works ----
    'moreSteps': ('To finish the setup', 'Чтобы закончить настройку', 'Da završite podešavanje'),
    'setupLater': ('Finish later', 'Закончить позже', 'Završi kasnije'),
    'setupUnfinished': ('The setup is not finished', 'Настройка не закончена', 'Podešavanje nije završeno'),
    'setupContinue': ('Continue the setup', 'Продолжить настройку', 'Nastavi podešavanje'),
    's7Why': (
        'Without this the phone can close Call Recorder after a while. Calls are still recorded, but the status '
        'icon disappears and the app can no longer warn you when something is wrong.',
        'Без этого телефон может через некоторое время закрыть Call Recorder. Звонки продолжат записываться, '
        'но значок состояния исчезнет, и приложение не сможет предупредить вас, если что-то пойдёт не так.',
        'Bez ovoga telefon može posle nekog vremena da zatvori Call Recorder. Pozivi se i dalje snimaju, ali '
        'ikona statusa nestaje i aplikacija više ne može da vas upozori kada nešto nije u redu.'),
    'openAppLaunch': ('Open “App launch”', 'Открыть «Запуск приложений»', 'Otvori „Pokretanje aplikacija“'),
    's7Skip': ('Skip this step', 'Пропустить этот шаг', 'Preskoči ovaj korak'),
    'stepReopen': ('Do this step now', 'Выполнить этот шаг', 'Uradi ovaj korak sada'),
    'semSkipped': ('Skipped', 'Пропущено', 'Preskočeno'),
    's7Done': ('The phone was told to leave the app running.', 'Телефону указано не закрывать приложение.', 'Telefonu je rečeno da ne zatvara aplikaciju.'),
    's7Skipped': (
        'Skipped. If the status icon ever disappears, come back to this step.',
        'Пропущено. Если значок состояния когда-нибудь исчезнет, вернитесь к этому шагу.',
        'Preskočeno. Ako ikona statusa ikada nestane, vratite se na ovaj korak.'),
    's7Waits': (
        'Keeps the phone from closing Call Recorder in the background.',
        'Чтобы телефон не закрывал Call Recorder в фоне.',
        'Da telefon ne zatvara Call Recorder u pozadini.'),
    's8Title': ('Transcripts of calls (optional)', 'Расшифровки звонков (по желанию)', 'Transkripti poziva (po želji)'),
    's8Text': (
        'Call Recorder can write down what was said in every call. Then you can read a call, and find it by any '
        'word that was said in it.',
        'Call Recorder может записывать текстом то, что было сказано в каждом звонке. Тогда звонок можно '
        'прочитать и найти по любому слову, которое в нём прозвучало.',
        'Call Recorder može da zapiše šta je rečeno u svakom pozivu. Tada poziv možete da pročitate i da ga '
        'pronađete po bilo kojoj reči koja je u njemu izgovorena.'),
    's8What': (
        'For this the app needs a speech model: one download of {mb} MB.',
        'Для этого приложению нужна модель речи: одна загрузка, {mb} МБ.',
        'Za to je aplikaciji potreban model govora: jedno preuzimanje, {mb} MB.'),
    's8Model': ('Model: {name}', 'Модель: {name}', 'Model: {name}'),
    's8Free': ('Free. No account and no payment.', 'Бесплатно. Без учётной записи и без оплаты.', 'Besplatno. Bez naloga i bez plaćanja.'),
    's8Private': (
        'Private. The text is written on this phone; no recording and no text is sent anywhere.',
        'Приватно. Текст создаётся на этом телефоне; ни запись, ни текст никуда не отправляются.',
        'Privatno. Tekst nastaje na ovom telefonu; ni snimak ni tekst se nikuda ne šalju.'),
    's8Optional': (
        'Optional. Recording works without it, and you can turn it on or off later in Settings.',
        'По желанию. Запись работает и без этого, а включить или выключить расшифровки можно позже в настройках.',
        'Po želji. Snimanje radi i bez toga, a transkripte možete kasnije da uključite ili isključite u podešavanjima.'),
    's8Languages': (
        'It understands English, Serbian, Russian and other European languages, and it makes mistakes, mostly in names and numbers.',
        'Она понимает русский, английский, сербский и другие европейские языки и иногда ошибается, чаще всего в именах и числах.',
        'Razume srpski, engleski, ruski i druge evropske jezike, a greši najčešće u imenima i brojevima.'),
    's8Button': ('Download {mb} MB', 'Скачать {mb} МБ', 'Preuzmi {mb} MB'),
    's8Skip': ('Not now', 'Не сейчас', 'Ne sada'),
    's8Done': (
        'Transcripts are on. The text of a call appears about a minute after it.',
        'Расшифровки включены. Текст звонка появляется примерно через минуту после него.',
        'Transkripti su uključeni. Tekst poziva se pojavljuje otprilike minut posle njega.'),
    's8Skipped': (
        'Not downloaded. You can do it any time in Settings → Transcripts.',
        'Не скачано. Это можно сделать в любое время: Настройки → Расшифровки.',
        'Nije preuzeto. To možete uraditi bilo kada: Podešavanja → Transkripti.'),
    's8Waits': (
        'Optional: the text of your calls, written on this phone.',
        'По желанию: текст ваших звонков, созданный на этом телефоне.',
        'Po želji: tekst vaših poziva, napisan na ovom telefonu.'),
    's9Title': ('Notes of calls (optional)', 'Заметки о звонках (по желанию)', 'Beleške o pozivima (po želji)'),
    's9Text': (
        'Call Recorder can also read each transcript and write short notes: what the call was about, the facts '
        'worth keeping, what has to be done, and questions that were left open.',
        'Call Recorder может также прочитать каждую расшифровку и сделать короткие заметки: о чём был звонок, '
        'что важно запомнить, что нужно сделать и какие вопросы остались без ответа.',
        'Call Recorder može i da pročita svaki transkript i napiše kratke beleške: o čemu je bio poziv, šta vredi '
        'zapamtiti, šta treba uraditi i koja pitanja su ostala bez odgovora.'),
    's9What': (
        'For this the app needs a second model, a language model: one download of {mb} MB, best over Wi-Fi.',
        'Для этого приложению нужна вторая модель, языковая: одна загрузка, {mb} МБ, лучше по Wi-Fi.',
        'Za to je aplikaciji potreban drugi model, jezički: jedno preuzimanje, {mb} MB, najbolje preko Wi-Fi mreže.'),
    's9Mistakes': (
        'It can miss things or get them wrong. For anything important, listen to the recording. The phone gets warm while it works.',
        'Она может что-то пропустить или понять неверно. Всё важное проверяйте по записи. Во время работы телефон нагревается.',
        'Može nešto da propusti ili pogrešno razume. Sve što je važno proverite na snimku. Telefon se greje dok radi.'),
    's9Done': (
        'Notes are on. They appear after the transcript of a call.',
        'Заметки включены. Они появляются после расшифровки звонка.',
        'Beleške su uključene. Pojavljuju se posle transkripta poziva.'),
    's9Skipped': (
        'Not downloaded. You can do it any time in Settings → Notes.',
        'Не скачано. Это можно сделать в любое время: Настройки → Заметки.',
        'Nije preuzeto. To možete uraditi bilo kada: Podešavanja → Beleške.'),
    's9Waits': (
        'Optional: topic, facts and to-dos of each call. Needs transcripts.',
        'По желанию: тема, факты и дела из каждого звонка. Нужны расшифровки.',
        'Po želji: tema, činjenice i obaveze iz svakog poziva. Potrebni su transkripti.'),

    # ---- Settings ----
    'recordCalls': ('Record calls', 'Записывать звонки', 'Snimaj pozive'),
    'recordCallsD': ('Every call, automatically', 'Каждый звонок, автоматически', 'Svaki poziv, automatski'),
    'secCalls': ('During and after calls', 'Во время и после звонка', 'Tokom i posle poziva'),
    'vibrate': ('Vibrate when recording starts', 'Вибрация в начале записи', 'Vibracija kada snimanje počne'),
    'vibrateD': (
        'One short buzz once call audio is arriving',
        'Одна короткая вибрация, когда начал поступать звук звонка',
        'Jedna kratka vibracija kada zvuk poziva počne da stiže'),
    'badge': ('REC badge on the call screen', 'Значок REC на экране звонка', 'Oznaka REC na ekranu poziva'),
    'badgeD': ('Not shown while the phone is locked', 'Не показывается, пока телефон заблокирован', 'Ne prikazuje se dok je telefon zaključan'),
    'confirmSaved': ('Confirm each saved call', 'Подтверждать каждую запись', 'Potvrdi svaki sačuvani poziv'),
    'confirmSavedD': (
        'A quiet notification after you hang up',
        'Тихое уведомление после завершения звонка',
        'Tiho obaveštenje kada prekinete vezu'),
    'secAudio': ('Audio', 'Звук', 'Zvuk'),
    'stereo': ('Separate channels', 'Раздельные каналы', 'Odvojeni kanali'),
    'stereoD': (
        'You in one ear, the other person in the other',
        'Вы в одном ухе, собеседник в другом',
        'Vi u jednom uhu, sagovornik u drugom'),
    'stereoInfo': (
        'A call has two voices: yours and the other person’s.\n\n'
        'On: each voice is kept apart in the same file. Transcripts are better this way: each voice is written down by '
        'itself, with who said what, and less is lost when both talk at once. In headphones you hear yourself in one ear '
        'and the other person in the other.\n\n'
        'Off: both voices are mixed together, as you hear them in a call. The files are half as large, but a transcript '
        'does not say who spoke.\n\n'
        'If you are not sure, leave it on. Applies from the next call.',
        'В звонке два голоса: ваш и собеседника.\n\n'
        'Включено: каждый голос хранится отдельно в том же файле. Так расшифровки лучше: каждый голос записывается '
        'текстом отдельно, видно, кто что сказал, и меньше теряется, когда говорят оба. В наушниках вы слышите себя в '
        'одном ухе, а собеседника в другом.\n\n'
        'Выключено: оба голоса смешаны вместе, как вы слышите их при разговоре. Файлы вдвое меньше, но в расшифровке '
        'не видно, кто говорил.\n\n'
        'Если не уверены, оставьте включённым. Применяется со следующего звонка.',
        'U pozivu su dva glasa: vaš i sagovornikov.\n\n'
        'Uključeno: svaki glas se čuva odvojeno u istom fajlu. Transkripti su tako bolji: svaki glas se zapisuje '
        'posebno, vidi se ko je šta rekao i manje se gubi kada oboje govore. U slušalicama sebe čujete u jednom uhu, '
        'a sagovornika u drugom.\n\n'
        'Isključeno: oba glasa su pomešana, kao što ih čujete u razgovoru. Fajlovi su upola manji, ali se u transkriptu '
        'ne vidi ko je govorio.\n\n'
        'Ako niste sigurni, ostavite uključeno. Važi od sledećeg poziva.'),
    'infoAbout': ('What is this: {name}', 'Что это: {name}', 'Šta je ovo: {name}'),
    'quality': ('Quality', 'Качество', 'Kvalitet'),
    'qualityInfo': (
        'How much detail of the sound is kept in the file. More detail sounds clearer and takes more space.\n\n'
        'Small: 32 kbit per second for each voice, about 29 MB for an hour of calls.\n'
        'Standard: 64 kbit per second for each voice, about 58 MB for an hour.\n'
        'High: 96 kbit per second for each voice, about 86 MB for an hour.\n\n'
        'With “Separate channels” off, the files are half as large.\n\n'
        'If you are not sure, keep Standard. The phone line itself limits the sound, so High makes only a small '
        'difference. Calls already recorded do not change.',
        'Сколько подробностей звука сохраняется в файле. Чем их больше, тем чище звук и тем больше места он занимает.\n\n'
        'Низкое: 32 кбит в секунду на каждый голос, около 29 МБ за час разговора.\n'
        'Обычное: 64 кбит в секунду на каждый голос, около 58 МБ за час.\n'
        'Высокое: 96 кбит в секунду на каждый голос, около 86 МБ за час.\n\n'
        'Если «Раздельные каналы» выключены, файлы вдвое меньше.\n\n'
        'Если не уверены, оставьте «Обычное». Звук ограничивает сама телефонная линия, поэтому «Высокое» даёт лишь '
        'небольшую разницу. Уже записанные звонки не меняются.',
        'Koliko detalja zvuka se čuva u fajlu. Što je više detalja, zvuk je jasniji i zauzima više prostora.\n\n'
        'Nizak: 32 kbit u sekundi za svaki glas, oko 29 MB za sat razgovora.\n'
        'Standardan: 64 kbit u sekundi za svaki glas, oko 58 MB za sat.\n'
        'Visok: 96 kbit u sekundi za svaki glas, oko 86 MB za sat.\n\n'
        'Kada su „Odvojeni kanali“ isključeni, fajlovi su upola manji.\n\n'
        'Ako niste sigurni, ostavite „Standardan“. Zvuk ograničava sama telefonska linija, pa „Visok“ donosi samo malu '
        'razliku. Već snimljeni pozivi se ne menjaju.'),
    'qSmall': ('Small', 'Низкое', 'Nizak'),
    'qStandard': ('Standard', 'Обычное', 'Standardan'),
    'qHigh': ('High', 'Высокое', 'Visok'),
    'mbPerMinute': (
        'About {mb} MB per minute. Applies from the next call.',
        'Около {mb} МБ в минуту. Применяется со следующего звонка.',
        'Oko {mb} MB po minutu. Važi od sledećeg poziva.'),
    'secStorage': ('Storage', 'Хранение', 'Čuvanje'),
    'deleteOld': ('Delete old recordings', 'Удалять старые записи', 'Briši stare snimke'),
    'deleteOldD': (
        'Starred recordings are always kept.',
        'Отмеченные записи не удаляются.',
        'Označeni snimci se uvek čuvaju.'),
    'deleteOldAsk': (
        'They are older than the time you chose. Their transcripts and notes go with them, and this cannot be undone. From now on recordings of that age are deleted by themselves.',
        'Они старше выбранного срока. Вместе с ними удаляются расшифровки и заметки, вернуть их нельзя. Дальше записи такого возраста будут удаляться сами.',
        'Stariji su od roka koji ste izabrali. Sa njima se brišu i transkripti i beleške, i to se ne može poništiti. Ubuduće se snimci te starosti brišu sami.'),
    'never': ('Never', 'Никогда', 'Nikad'),
    'after30': ('After 30 days', 'Через 30 дней', 'Posle 30 dana'),
    'after90': ('After 90 days', 'Через 90 дней', 'Posle 90 dana'),
    'afterYear': ('After a year', 'Через год', 'Posle godinu dana'),
    'folder': ('Folder', 'Папка', 'Folder'),
    # ---- backup ----
    'backupAll': ('Back up everything', 'Сохранить копию всего', 'Napravi rezervnu kopiju'),
    'backupAllD': (
        'All recordings, transcripts, notes and stars in one file.',
        'Все записи, расшифровки, заметки и отметки в одном файле.',
        'Svi snimci, transkripti, beleške i zvezdice u jednom fajlu.'),
    'backupLast': ('Last backup: {date}.', 'Последняя копия: {date}.', 'Poslednja kopija: {date}.'),
    'backupNever': ('No backup has been made yet.', 'Копия ещё не делалась.', 'Kopija još nije napravljena.'),
    'backupRunning': ('Saving the backup… {done} of {total}', 'Сохранение копии… {done} из {total}', 'Čuvanje kopije… {done} od {total}'),
    'backupDone': ('Backup saved. Recordings in it: {n}.', 'Копия сохранена. Записей в ней: {n}.', 'Kopija je sačuvana. Snimaka u njoj: {n}.'),
    'backupFailed': (
        'The backup was not saved. Check that there is enough free space and try again.',
        'Копия не сохранена. Проверьте, хватает ли свободного места, и попробуйте ещё раз.',
        'Kopija nije sačuvana. Proverite da li ima dovoljno slobodnog prostora i pokušajte ponovo.'),
    'restore': ('Restore from a backup', 'Восстановить из копии', 'Vrati iz rezervne kopije'),
    'restoreD': (
        'Adds the calls from a backup file to this phone. Nothing is deleted.',
        'Добавляет звонки из файла копии на этот телефон. Ничего не удаляется.',
        'Dodaje pozive iz fajla kopije na ovaj telefon. Ništa se ne briše.'),
    'restoreRunning': ('Reading the backup… {done}', 'Чтение копии… {done}', 'Čitanje kopije… {done}'),
    'restoreDone': (
        'Recordings added: {added}. Already on this phone: {skipped}.',
        'Добавлено записей: {added}. Уже были на телефоне: {skipped}.',
        'Dodato snimaka: {added}. Već na telefonu: {skipped}.'),
    'restoreNotBackup': (
        'This file is not a Call Recorder backup. Nothing was changed.',
        'Этот файл — не копия Call Recorder. Ничего не изменено.',
        'Ovaj fajl nije rezervna kopija aplikacije Call Recorder. Ništa nije promenjeno.'),
    'restoreFailed': (
        'The backup could not be read to the end. What was added before that stays.',
        'Копию не удалось прочитать до конца. То, что успело добавиться, осталось.',
        'Kopija nije pročitana do kraja. Ono što je dodato pre toga ostaje.'),
    # ---- transcripts ----
    'secText': ('Transcripts', 'Расшифровки', 'Transkripti'),
    'textOn': ('Transcribe calls', 'Расшифровывать звонки', 'Transkribuj pozive'),
    'textOnD': ('On this phone, after each call', 'На этом телефоне, после каждого звонка', 'Na ovom telefonu, posle svakog poziva'),
    'speechModel': ('Speech model', 'Модель речи', 'Model govora'),
    'speechMissing': ('Not downloaded. {mb} MB, once.', 'Не скачана. {mb} МБ, один раз.', 'Nije preuzet. {mb} MB, jednom.'),
    'speechDownloading': ('Downloading… {done} of {total} MB', 'Скачивание… {done} из {total} МБ', 'Preuzimanje… {done} od {total} MB'),
    'speechChecking': ('Checking the files…', 'Проверка файлов…', 'Provera fajlova…'),
    'speechReady': ('On this phone. Works without the internet.', 'На этом телефоне. Работает без интернета.', 'Na ovom telefonu. Radi bez interneta.'),
    'speechFailedNetwork': (
        'The download stopped. Check the connection and try again: it goes on from where it stopped.',
        'Скачивание остановилось. Проверьте связь и попробуйте ещё раз: оно продолжится с того же места.',
        'Preuzimanje je stalo. Proverite vezu i pokušajte ponovo: nastavlja se odakle je stalo.'),
    'speechFailedSpace': (
        'Not enough free space. The speech model takes 700 MB.',
        'Не хватает свободного места. Модель речи занимает 700 МБ.',
        'Nema dovoljno slobodnog prostora. Model govora zauzima 700 MB.'),
    'speechFailedDamaged': (
        'The file arrived damaged and was deleted. Try again.',
        'Файл пришёл повреждённым и был удалён. Попробуйте ещё раз.',
        'Fajl je stigao oštećen i izbrisan je. Pokušajte ponovo.'),
    'speechUnsupported': (
        'This phone cannot run the speech model.',
        'Этот телефон не может запустить модель речи.',
        'Ovaj telefon ne može da pokrene model govora.'),
    'speechAskTitle': ('Download the speech model?', 'Скачать модель речи?', 'Preuzeti model govora?'),
    'speechAskText': (
        'Transcripts are written on this phone, and nothing is sent anywhere. For that a speech model is downloaded '
        'once: {mb} MB, best over Wi-Fi. It understands English, Serbian and Russian. It makes mistakes, more of them '
        'on a bad line.',
        'Расшифровки делаются на этом телефоне, и ничего никуда не отправляется. Для этого один раз скачивается '
        'модель речи: {mb} МБ, лучше по Wi-Fi. Она понимает английский, сербский и русский. Она ошибается, '
        'и чаще при плохой связи.',
        'Transkripti se prave na ovom telefonu i ništa se nikuda ne šalje. Za to se jednom preuzima model govora: '
        '{mb} MB, najbolje preko Wi-Fi mreže. Razume engleski, srpski i ruski. Pravi greške, i to više kada je veza loša.'),
    'download': ('Download', 'Скачать', 'Preuzmi'),
    'speechDeleteTitle': ('Delete the speech model?', 'Удалить модель речи?', 'Izbrisati model govora?'),
    'speechDeleteText': (
        'New calls will not be transcribed. The transcripts you already have stay.',
        'Новые звонки не будут расшифровываться. Уже готовые расшифровки останутся.',
        'Novi pozivi se neće transkribovati. Transkripti koje već imate ostaju.'),
    'textOlder': ('Calls without a transcript: {n}', 'Звонков без расшифровки: {n}', 'Poziva bez transkripta: {n}'),
    'textOlderD': ('Calls recorded before transcripts were turned on', 'Звонки, записанные до включения расшифровок', 'Pozivi snimljeni pre uključivanja transkripata'),
    'textOlderDo': ('Transcribe them', 'Расшифровать', 'Transkribuj'),
    'textWaiting': ('Transcribing. Calls left: {n}', 'Идёт расшифровка. Осталось звонков: {n}', 'Transkribovanje je u toku. Preostalo poziva: {n}'),
    'textWorking': ('Transcribing… {percent} %', 'Расшифровка… {percent} %', 'Transkribovanje… {percent} %'),
    'textTitle': ('Transcript', 'Расшифровка', 'Transkript'),
    'textNote': (
        'Transcribed on this phone. It can contain mistakes.',
        'Расшифровано на этом телефоне. Возможны ошибки.',
        'Transkribovano na ovom telefonu. Moguće su greške.'),
    'textNone': ('No speech was found in this call.', 'В этом звонке не найдено речи.', 'U ovom pozivu nije pronađen govor.'),
    'textNotYet': (
        'This call has no transcript yet.',
        'У этого звонка пока нет расшифровки.',
        'Ovaj poziv još nema transkript.'),
    'textFailed': ('This call could not be transcribed.', 'Этот звонок не удалось расшифровать.', 'Ovaj poziv nije mogao da se transkribuje.'),
    'textRetry': ('Try again', 'Попробовать ещё раз', 'Pokušaj ponovo'),
    'textDo': ('Transcribe this call', 'Расшифровать этот звонок', 'Transkribuj ovaj poziv'),
    'busyStep': ('{n} of 2 · {what}', '{n} из 2 · {what}', '{n} od 2 · {what}'),
    'readyText': ('Transcript ready', 'Расшифровка готова', 'Transkript je spreman'),
    'readyBoth': ('Transcript and notes ready', 'Расшифровка и заметки готовы', 'Transkript i beleške su spremni'),
    'textQueued': ('Waiting for its turn…', 'Ждёт своей очереди…', 'Čeka na red…'),
    'textOff': (
        'Transcripts are not set up yet. They are written on this phone by a speech model that is downloaded once.',
        'Расшифровки ещё не настроены. Их делает на этом телефоне модель речи, которая скачивается один раз.',
        'Transkripti još nisu podešeni. Pravi ih na ovom telefonu model govora koji se preuzima jednom.'),
    'textAgain': ('Transcribe again', 'Расшифровать заново', 'Transkribuj ponovo'),
    'textAgainAsk': (
        'Transcribe this call again?',
        'Расшифровать этот звонок заново?',
        'Transkribovati ovaj poziv ponovo?'),
    'textAgainWarning': (
        'The transcript and the notes of this call are deleted and written anew. This takes about a minute.',
        'Расшифровка и заметки этого звонка удалятся и будут написаны заново. Это займёт около минуты.',
        'Transkript i beleške ovog poziva se brišu i pišu ponovo. To traje oko jedan minut.'),
    'textYou': ('You', 'Вы', 'Vi'),
    'textOther': ('Other person', 'Собеседник', 'Sagovornik'),
    'textSetUp': ('Set up transcripts', 'Настроить расшифровки', 'Podesi transkripte'),
    'textFollow': ('Go to the current line', 'К текущей фразе', 'Na trenutnu rečenicu'),
    'textCopy': ('Copy the transcript', 'Скопировать расшифровку', 'Kopiraj transkript'),
    'textCopied': ('Transcript copied', 'Расшифровка скопирована', 'Transkript je kopiran'),
    'secNotes': ('Notes', 'Заметки', 'Beleške'),
    'notesOn': ('Write notes of calls', 'Делать заметки о звонках', 'Piši beleške o pozivima'),
    'notesOnD': (
        'Topic, facts, to-dos and open questions, on this phone, after each transcript',
        'Тема, факты, дела и открытые вопросы, на этом телефоне, после каждой расшифровки',
        'Tema, činjenice, obaveze i otvorena pitanja, na ovom telefonu, posle svakog transkripta'),
    'notesModel': ('Language model', 'Языковая модель', 'Jezički model'),
    'notesNeedText': (
        'Notes are written from transcripts. For new calls, turn on “Transcribe calls” too.',
        'Заметки делаются по расшифровкам. Для новых звонков включите и «Расшифровывать звонки».',
        'Beleške se pišu iz transkripata. Za nove pozive uključite i „Transkribuj pozive“.'),
    'notesUnsupported': (
        'This phone cannot run the language model. It needs at least 6 GB of memory.',
        'Этот телефон не может запустить языковую модель. Ей нужно не меньше 6 ГБ памяти.',
        'Ovaj telefon ne može da pokrene jezički model. Potrebno mu je najmanje 6 GB memorije.'),
    'notesFailedSpace': (
        'Not enough free space. The language model takes 2.5 GB.',
        'Не хватает свободного места. Языковая модель занимает 2,5 ГБ.',
        'Nema dovoljno slobodnog prostora. Jezički model zauzima 2,5 GB.'),
    'notesAskTitle': ('Download the language model?', 'Скачать языковую модель?', 'Preuzeti jezički model?'),
    'notesAskText': (
        'Notes are written on this phone, and nothing is sent anywhere. For that a language model is downloaded once: '
        '{mb} MB, best over Wi-Fi. It is free. It can miss things or get them wrong.',
        'Заметки делаются на этом телефоне, и ничего никуда не отправляется. Для этого один раз скачивается языковая '
        'модель: {mb} МБ, лучше по Wi-Fi. Это бесплатно. Она может что-то пропустить или понять неверно.',
        'Beleške se pišu na ovom telefonu i ništa se nikuda ne šalje. Za to se jednom preuzima jezički model: {mb} MB, '
        'najbolje preko Wi-Fi mreže. Besplatno je. Može nešto da propusti ili pogrešno razume.'),
    'notesDeleteTitle': ('Delete the language model?', 'Удалить языковую модель?', 'Izbrisati jezički model?'),
    'notesDeleteText': (
        'New calls will get no notes. The notes you already have stay.',
        'Для новых звонков заметок не будет. Уже готовые заметки останутся.',
        'Novi pozivi neće dobiti beleške. Beleške koje već imate ostaju.'),
    'notesOlder': ('Transcripts without notes: {n}', 'Расшифровок без заметок: {n}', 'Transkripata bez beležaka: {n}'),
    'notesOlderD': (
        'The phone works hard and gets warm. Best done while it is charging.',
        'Телефон сильно нагружается и нагревается. Лучше делать это на зарядке.',
        'Telefon radi punom snagom i greje se. Najbolje je dok se puni.'),
    'notesDo': ('Write notes', 'Сделать заметки', 'Napiši beleške'),
    'notesWaiting': ('Writing notes. Calls left: {n}', 'Делаются заметки. Осталось звонков: {n}', 'Pišu se beleške. Preostalo poziva: {n}'),
    'notesWorking': ('Writing notes…', 'Делаются заметки…', 'Pišu se beleške…'),
    'notesTitle': ('Notes', 'Заметки', 'Beleške'),
    'notesFacts': ('Facts', 'Факты', 'Činjenice'),
    'notesTodo': ('To do', 'Сделать', 'Uraditi'),
    'notesOpen': ('Left open', 'Осталось без ответа', 'Ostalo bez odgovora'),
    'notesNote': (
        'Written on this phone by a language model. Check anything important in the recording.',
        'Сделано на этом телефоне языковой моделью. Всё важное проверяйте по записи.',
        'Napisao je jezički model na ovom telefonu. Sve što je važno proverite na snimku.'),
    'notesNone': ('Too little was said in this call for notes.', 'В этом звонке сказано слишком мало для заметок.', 'U ovom pozivu je rečeno premalo za beleške.'),
    'notesFailed': ('The notes of this call could not be written.', 'Не удалось сделать заметки об этом звонке.', 'Beleške o ovom pozivu nisu mogle da se napišu.'),
    'notesSetUp': ('Set up notes', 'Настроить заметки', 'Podesi beleške'),
    'notesOffer': (
        'Topic, facts and to-dos can be written from this transcript.',
        'По этой расшифровке можно записать тему, факты и дела.',
        'Iz ovog transkripta mogu da se napišu tema, činjenice i obaveze.'),
    'notesCopy': ('Copy the notes', 'Скопировать заметки', 'Kopiraj beleške'),
    'notesCopied': ('Notes copied', 'Заметки скопированы', 'Beleške su kopirane'),
    'searchHintText': ('Name, number or words from a call', 'Имя, номер или слова из звонка', 'Ime, broj ili reči iz poziva'),
    'backupFileName': ('Call Recorder backup {date}', 'Call Recorder копия {date}', 'Call Recorder kopija {date}'),
    'internalStorage': ('Internal storage', 'Внутренняя память', 'Interna memorija'),
    'secApp': ('App', 'Приложение', 'Aplikacija'),
    'version': ('Version', 'Версия', 'Verzija'),
    'updateCheck': ('Check for updates', 'Проверить обновления', 'Proveri ažuriranja'),
    'updateHave': ('Version {version}', 'Версия {version}', 'Verzija {version}'),
    'updateChecking': ('Checking…', 'Проверка…', 'Provera…'),
    'updateLatest': ('You have the latest version', 'У вас последняя версия', 'Imate najnoviju verziju'),
    'updateCant': (
        'Can’t check right now. Check the internet connection.',
        'Сейчас проверить не удаётся. Проверьте подключение к интернету.',
        'Provera trenutno nije moguća. Proverite internet vezu.'),
    'updateAuto': ('Look for new versions automatically', 'Искать новые версии автоматически', 'Automatski traži nove verzije'),
    'updateAutoD': (
        'Asks GitHub, and with a code the update storage, when the app is opened. Nothing about you or your calls is sent',
        'Спрашивает GitHub, а с кодом и хранилище обновлений, когда вы открываете приложение. О вас и ваших звонках ничего не отправляется',
        'Pita GitHub, a sa kodom i skladište ažuriranja, kada otvorite aplikaciju. O vama i vašim pozivima se ništa ne šalje'),
    # The update code: typed once, it leads the app to the updates that are not public.
    'updateCode': ('Update code', 'Код обновлений', 'Kôd za ažuriranja'),
    'updateCodeNone': (
        'Not entered. Updates will soon need it',
        'Не введён. Скоро обновления будут приходить только с ним',
        'Nije unet. Ažuriranja će uskoro stizati samo sa njim'),
    'updateCodeOn': (
        'Entered. Updates arrive with it',
        'Введён. Обновления приходят с ним',
        'Unet. Ažuriranja stižu sa njim'),
    'updateCodeOld': (
        'This code no longer works. Ask for the new one',
        'Этот код больше не действует. Попросите новый',
        'Ovaj kôd više ne važi. Zatražite novi'),
    'updateCodeAsk': (
        'Type the code you got from the person who gave you the app. Updates will soon arrive only with it.',
        'Введите код, который вам прислал тот, кто дал приложение. Скоро обновления будут приходить только с ним.',
        'Unesite kôd koji vam je poslala osoba od koje ste dobili aplikaciju. Ažuriranja će uskoro stizati samo sa njim.'),
    'updateCodeSave': ('Save', 'Сохранить', 'Sačuvaj'),
    'updateCodeShape': (
        'A code has 16 letters and digits',
        'В коде 16 букв и цифр',
        'Kôd ima 16 slova i cifara'),
    'updateCodeWrong': (
        'This code does not fit. Check it with the person who gave you the app',
        'Этот код не подходит. Уточните его у того, кто дал вам приложение',
        'Ovaj kôd ne odgovara. Proverite ga sa osobom od koje ste dobili aplikaciju'),
    'updateCodeOffline': (
        'No connection. Try again',
        'Нет соединения. Попробуйте ещё раз',
        'Nema veze. Pokušajte ponovo'),
    'updateCodeAccepted': ('Code accepted', 'Код принят', 'Kôd je prihvaćen'),
    'updateCodeHint': (
        'Enter the update code to keep getting updates',
        'Введите код обновлений, чтобы и дальше получать обновления',
        'Unesite kôd za ažuriranja da biste i dalje dobijali ažuriranja'),
    'updateCodeEnter': ('Enter the code', 'Ввести код', 'Unesi kôd'),
    'updateTitle': ('Update Call Recorder?', 'Обновить Call Recorder?', 'Ažurirati Call Recorder?'),
    'updatingTitle': ('Updating Call Recorder', 'Обновление Call Recorder', 'Ažuriranje aplikacije Call Recorder'),
    'updateText': (
        'Version {next} is available. You have {now}. Your recordings and settings stay.',
        'Доступна версия {next}. У вас {now}. Записи и настройки останутся.',
        'Dostupna je verzija {next}. Imate {now}. Snimci i podešavanja ostaju.'),
    'updateNews': ('What is new', 'Что нового', 'Šta je novo'),
    'updateYes': ('Update', 'Обновить', 'Ažuriraj'),
    'updateNo': ('Not now', 'Не сейчас', 'Ne sada'),
    'updateBytes': ('{done} of {total} MB', '{done} из {total} МБ', '{done} od {total} MB'),
    'updateWaiting': (
        'Waiting until the call or its transcript is finished…',
        'Ждём, пока закончится звонок или его расшифровка…',
        'Čeka se da se završi poziv ili njegov transkript…'),
    'updateInstalling': (
        'If Android asks, confirm the update. Call Recorder closes while it is updated. If it does not open again by itself, open it.',
        'Если Android спросит, подтвердите обновление. Call Recorder закроется на время обновления. Если он не откроется сам, откройте его.',
        'Ako Android pita, potvrdite ažuriranje. Call Recorder se zatvara dok se ažurira. Ako se ne otvori sam, otvorite ga.'),
    'updateFailed': (
        'The update did not work. Nothing has changed, and Call Recorder will offer it again tomorrow.',
        'Обновить не удалось. Ничего не изменилось, завтра Call Recorder предложит обновление ещё раз.',
        'Ažuriranje nije uspelo. Ništa se nije promenilo, a Call Recorder će ga sutra ponovo ponuditi.'),

    # ---- what fixes a recorder that is down: the button is named after the action ----
    'actionDebugging': ('Turn on Wireless debugging', 'Включить отладку по Wi-Fi', 'Uključi bežično otklanjanje grešaka'),
    'actionPairAgain': ('Pair again', 'Подключить заново', 'Upari ponovo'),
    'actionOpenSetup': ('Open the setup', 'Открыть настройку', 'Otvori podešavanje'),

    # ---- before the setup ----
    'cardSetupTitle': ('Set up recording', 'Настройте запись', 'Podesite snimanje'),
    'notifTitle': ('Allow notifications first', 'Сначала разрешите уведомления', 'Prvo dozvolite obaveštenja'),
    'notifText': (
        'While you are in the phone settings, Call Recorder shows the next thing to tap as a notification. '
        'The pairing code is typed into a notification too.',
        'Пока вы в настройках телефона, Call Recorder показывает в уведомлении, что нажать дальше. '
        'Код подключения тоже вводится в уведомлении.',
        'Dok ste u podešavanjima telefona, Call Recorder u obaveštenju prikazuje šta treba dodirnuti. '
        'I kôd za uparivanje se unosi u obaveštenje.'),
    'whatChanges': ('What does this change on my phone?', 'Что это меняет в телефоне?', 'Šta ovo menja na telefonu?'),
    'whatChangesText': (
        'The setup turns on two settings of the phone: “Developer options” and, inside them, “Wireless debugging”. '
        'Call Recorder connects to them from inside the phone to start its recorder, and allows itself what it needs, installing its own updates included. '
        'To undo it, uninstall Call Recorder, turn “Developer options” off in the phone settings and restart the phone.',
        'Настройка включает две настройки телефона: раздел «Для разработчиков» и в нём «Отладка по Wi-Fi». '
        'Call Recorder подключается к ним изнутри телефона, чтобы запустить запись, и даёт себе нужные разрешения, в том числе на установку своих обновлений. '
        'Чтобы всё вернуть, удалите Call Recorder, выключите раздел «Для разработчиков» в настройках телефона '
        'и перезагрузите телефон.',
        'Podešavanje uključuje dva podešavanja telefona: „Opcije za programere“ i u njima „Bežično otklanjanje grešaka“. '
        'Call Recorder se povezuje sa njima iz samog telefona da bi pokrenuo snimanje i daje sebi potrebne dozvole, i za instaliranje svojih ažuriranja. '
        'Da sve vratite, deinstalirajte Call Recorder, isključite „Opcije za programere“ u podešavanjima telefona '
        'i restartujte telefon.'),

    # ---- step 6 and the end of the setup ----
    's6Waiting': ('Waiting for your first call…', 'Ожидание первого звонка…', 'Čeka se prvi poziv…'),
    's6Done': ('The first call was recorded.', 'Первый звонок записан.', 'Prvi poziv je snimljen.'),
    's6Skipped': ('Skipped.', 'Пропущено.', 'Preskočeno.'),
    's6Skip': ('Skip the test call', 'Пропустить пробный звонок', 'Preskoči probni poziv'),
    's6Waits': (
        'One call shows whether recording works on this phone.',
        'Один звонок покажет, работает ли запись на этом телефоне.',
        'Jedan poziv pokazuje da li snimanje radi na ovom telefonu.'),
    'doneTitle': ('Recording is on', 'Запись включена', 'Snimanje je uključeno'),
    'doneText': (
        'Every call is recorded automatically from now on.',
        'С этого момента каждый звонок записывается автоматически.',
        'Od sada se svaki poziv snima automatski.'),
    'keepDone': ('I have done this', 'Это сделано', 'Ovo je urađeno'),
    'stepsDone': ('The setup, step by step', 'Настройка по шагам', 'Podešavanje po koracima'),

    # ---- several recordings at once ----
    'selectedCount': ('{n} selected', 'Выбрано: {n}', 'Izabrano: {n}'),
    'deleteManyTitle': (
        '{n, plural, =1{Delete 1 recording?} other{Delete {n} recordings?}}',
        '{n, plural, one{Удалить {n} запись?} few{Удалить {n} записи?} many{Удалить {n} записей?} other{Удалить {n} записи?}}',
        '{n, plural, one{Izbrisati {n} snimak?} few{Izbrisati {n} snimka?} other{Izbrisati {n} snimaka?}}'),

    # ---- permissions that are all granted, and undoing the setup ----
    'permsAllOk': ('All five permissions are granted', 'Все пять разрешений выданы', 'Svih pet dozvola je odobreno'),
    'permsAllOkD': (
        'Notifications, file access, call log, display over other apps, battery.',
        'Уведомления, доступ к файлам, журнал звонков, поверх других приложений, батарея.',
        'Obaveštenja, pristup datotekama, evidencija poziva, prikaz preko drugih aplikacija, baterija.'),
    'permsShow': ('Show', 'Показать', 'Prikaži'),
    'undoSetup': ('Undo the setup', 'Отменить настройку', 'Poništi podešavanje'),
    'undoSetupD': ('How to turn everything off again', 'Как всё выключить обратно', 'Kako sve ponovo isključiti'),
    'undoText': (
        'To undo the setup, uninstall Call Recorder, turn “Developer options” off in the phone settings and restart '
        'the phone. To only pause recording, turn off “Record calls” at the top of this page.',
        'Чтобы отменить настройку, удалите Call Recorder, выключите раздел «Для разработчиков» в настройках телефона '
        'и перезагрузите телефон. Чтобы только приостановить запись, выключите «Записывать звонки» вверху этой страницы.',
        'Da poništite podešavanje, deinstalirajte Call Recorder, isključite „Opcije za programere“ u podešavanjima '
        'telefona i restartujte telefon. Da samo pauzirate snimanje, isključite „Snimaj pozive“ na vrhu ove stranice.'),
}

# Placeholders that are not plain text.
META = {
    'permsLeft': {'placeholders': {'n': {'type': 'int'}}},
    'stepOf': {'placeholders': {'n': {'type': 'int'}, 'total': {'type': 'int'}}},
    's8What': {'placeholders': {'mb': {'type': 'int'}}},
    's8Button': {'placeholders': {'mb': {'type': 'int'}}},
    's8Model': {'placeholders': {'name': {'type': 'String'}}},
    'infoAbout': {'placeholders': {'name': {'type': 'String'}}},
    'selectedCount': {'placeholders': {'n': {'type': 'int'}}},
    'deleteManyTitle': {'placeholders': {'n': {'type': 'int'}}},
    'copied': {'placeholders': {'number': {'type': 'String'}}},
    'testFailed': {'placeholders': {'detail': {'type': 'String'}}},
    'mbPerMinute': {'placeholders': {'mb': {'type': 'String'}}},
    'speechMissing': {'placeholders': {'mb': {'type': 'int'}}},
    'speechAskText': {'placeholders': {'mb': {'type': 'int'}}},
    'speechDownloading': {'placeholders': {'done': {'type': 'int'}, 'total': {'type': 'int'}}},
    's9What': {'placeholders': {'mb': {'type': 'int'}}},
    'notesAskText': {'placeholders': {'mb': {'type': 'int'}}},
    'notesOlder': {'placeholders': {'n': {'type': 'int'}}},
    'notesWaiting': {'placeholders': {'n': {'type': 'int'}}},
    'textOlder': {'placeholders': {'n': {'type': 'int'}}},
    'textWaiting': {'placeholders': {'n': {'type': 'int'}}},
    'textWorking': {'placeholders': {'percent': {'type': 'int'}}},
    'backupLast': {'placeholders': {'date': {'type': 'String'}}},
    'backupFileName': {'placeholders': {'date': {'type': 'String'}}},
    'backupRunning': {'placeholders': {'done': {'type': 'int'}, 'total': {'type': 'int'}}},
    'backupDone': {'placeholders': {'n': {'type': 'int'}}},
    'restoreRunning': {'placeholders': {'done': {'type': 'int'}}},
    'restoreDone': {'placeholders': {'added': {'type': 'int'}, 'skipped': {'type': 'int'}}},
}

here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', 'lib', 'l10n')
for i, lang in enumerate(['en', 'ru', 'sr']):
    arb = {'@@locale': lang}
    for key, texts in T.items():
        arb[key] = texts[i]
        if lang == 'en' and key in META:
            arb['@' + key] = META[key]
    with open(os.path.join(out, f'app_{lang}.arb'), 'w', encoding='utf-8') as f:
        json.dump(arb, f, ensure_ascii=False, indent=2)
        f.write('\n')
print(len(T), 'texts written for en, ru, sr')
