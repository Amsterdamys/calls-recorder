// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class LRu extends L {
  LRu([String locale = 'ru']) : super(locale);

  @override
  String get cancel => 'Отмена';

  @override
  String get delete => 'Удалить';

  @override
  String get allow => 'Разрешить';

  @override
  String get close => 'Закрыть';

  @override
  String get starting => 'Запуск…';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Как в телефоне';

  @override
  String get openAppSettings => 'Открыть настройки приложения';

  @override
  String get openFailed => 'Не удалось открыть эту запись';

  @override
  String get deleteTitle => 'Удалить запись?';

  @override
  String get deleteFinal => 'Это нельзя отменить.';

  @override
  String get deleteWithText =>
      'Расшифровка и заметки тоже удалятся. Это нельзя отменить.';

  @override
  String get deleteFailed => 'Не удалено: телефон не разрешил.';

  @override
  String copied(String number) {
    return 'Скопировано: $number';
  }

  @override
  String get searchHint => 'Имя или номер';

  @override
  String get filterAll => 'Все';

  @override
  String get filterIncoming => 'Вход.';

  @override
  String get filterOutgoing => 'Исход.';

  @override
  String get showAll => 'Показать все';

  @override
  String get showStarred => 'Показать только отмеченные';

  @override
  String get search => 'Поиск';

  @override
  String get searchClose => 'Закрыть поиск';

  @override
  String get searchClear => 'Очистить';

  @override
  String get emptyIncoming => 'Входящих звонков нет';

  @override
  String get emptyOutgoing => 'Исходящих звонков нет';

  @override
  String get emptyNoMatch => 'Ничего не найдено';

  @override
  String get emptyNone => 'Записей пока нет';

  @override
  String get emptyDirectionHint =>
      'Запись, у которой направление неизвестно, показана только во вкладке «Все».';

  @override
  String get emptyNoMatchHint => 'Попробуйте другое имя или номер.';

  @override
  String get emptyNoMatchHintText =>
      'Попробуйте другое имя, номер или слово из разговора.';

  @override
  String get emptyStarred => 'Отмеченных записей нет';

  @override
  String get emptyStarredHint =>
      'Отметьте запись в её меню ⋮, и она появится здесь.';

  @override
  String get emptyNoAccessHint =>
      'Разрешите доступ к файлам на странице «Состояние», чтобы здесь показывались записи.';

  @override
  String get emptySetupHint =>
      'Сначала завершите настройку. После этого здесь будет появляться каждый звонок.';

  @override
  String get emptyHint => 'Звонки появляются здесь после завершения разговора.';

  @override
  String get unknownNumber => 'Неизвестный номер';

  @override
  String get menuStar => 'Отметить';

  @override
  String get menuUnstar => 'Снять отметку';

  @override
  String get play => 'Воспроизвести';

  @override
  String get pause => 'Пауза';

  @override
  String get playbackSpeed => 'Скорость воспроизведения';

  @override
  String get semDone => 'Выполнено';

  @override
  String get semOk => 'В порядке';

  @override
  String get semProblem => 'Проблема';

  @override
  String get semWaits => 'Ожидает';

  @override
  String get semIncoming => 'Входящий звонок';

  @override
  String get semOutgoing => 'Исходящий звонок';

  @override
  String get semStarred => 'Отмечено';

  @override
  String get semSelect => 'Выбрать';

  @override
  String get menuCall => 'Позвонить';

  @override
  String get dialFailed =>
      'На этом телефоне не найдено приложение для звонков.';

  @override
  String get menuCopy => 'Скопировать номер';

  @override
  String get menuShare => 'Поделиться';

  @override
  String get back10 => 'Назад на 10 секунд';

  @override
  String get forward10 => 'Вперёд на 10 секунд';

  @override
  String get today => 'Сегодня';

  @override
  String get yesterday => 'Вчера';

  @override
  String get tipReady => 'Готово к записи';

  @override
  String get tipReadyUnfinished => 'Готово к записи · выданы не все разрешения';

  @override
  String get tipRecording => 'Идёт запись звонка';

  @override
  String get tipStarting => 'Запись запускается';

  @override
  String get tipOff => 'Запись выключена';

  @override
  String get tipProblem => 'Запись не идёт';

  @override
  String get cardOffDetail => 'Звонки не записываются.';

  @override
  String get turnOn => 'Включить';

  @override
  String get cardRecording => 'Идёт запись';

  @override
  String get cardBothSides => 'Записываются оба собеседника.';

  @override
  String get cardAudioArriving => 'Звук звонка поступает.';

  @override
  String get cardStartingTitle => 'Запись начинается…';

  @override
  String get cardStartingDetail => 'Ожидание звука звонка.';

  @override
  String get cardCallNotRecorded => 'Этот звонок НЕ записывается';

  @override
  String get cardNoAudio => 'Звук звонка не поступает.';

  @override
  String get cardReadyDetail => 'Каждый звонок записывается автоматически.';

  @override
  String get actionSetUp => 'Начать настройку';

  @override
  String get actionDetails => 'Посмотреть, что не так';

  @override
  String permsLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Не выдано $n разрешения',
      many: 'Не выдано $n разрешений',
      few: 'Не выдано $n разрешения',
      one: 'Не выдано $n разрешение',
    );
    return '$_temp0';
  }

  @override
  String get statusTitle => 'Состояние';

  @override
  String get testOk => 'Звук звонка доступен. Следующий звонок будет записан.';

  @override
  String testFailed(String detail) {
    return 'Проверка не прошла: $detail';
  }

  @override
  String get sectionRecording => 'Запись';

  @override
  String get itemSetup => 'Первая настройка';

  @override
  String get itemSetupOk => 'Выполнена. Call Recorder сам запускает запись.';

  @override
  String get itemSetupNo =>
      'Нужна один раз, чтобы получить доступ к звуку звонка.';

  @override
  String get itemRecorder => 'Запись запущена';

  @override
  String get itemRecorderWaits =>
      'Запустится, как только настройка будет завершена.';

  @override
  String get itemAudio => 'Звук звонка доступен';

  @override
  String get itemAudioOk => 'Проверяется автоматически каждые несколько минут.';

  @override
  String get itemAudioNo => 'Ещё не проверялся.';

  @override
  String get testButton => 'Проверить звук звонка сейчас';

  @override
  String get testWaits => 'Можно будет, когда запись запустится.';

  @override
  String get sectionPermissions => 'Разрешения';

  @override
  String get permNotifications => 'Уведомления';

  @override
  String get permNotificationsD =>
      'Значок состояния и предупреждение, когда звонок не записывается.';

  @override
  String get permFiles => 'Доступ к файлам';

  @override
  String get permFilesD => 'Нужен, чтобы показывать и воспроизводить записи.';

  @override
  String get permCallLog => 'Журнал звонков';

  @override
  String get permCallLogD => 'Показывает, с кем был каждый звонок.';

  @override
  String get permOverlay => 'Поверх других приложений';

  @override
  String get permOverlayD => 'Значок REC на экране звонка.';

  @override
  String get permBattery => 'Без ограничений батареи';

  @override
  String get permBatteryD =>
      'Чтобы значок состояния и предупреждения работали в фоне.';

  @override
  String get restrictedHint =>
      'Если переключатель серый и телефон пишет «Контролируется настройками с ограниченным доступом»: откройте настройки приложения кнопкой ниже, нажмите ⋮ в правом верхнем углу и выберите «Разрешить доступ к настройкам». Затем снова нажмите здесь «Разрешить».';

  @override
  String get statusFooter =>
      'После перезагрузки телефона запись запускается сама, как только телефон разблокирован и подключён к Wi-Fi. Если звонки не записываются, вы получите уведомление с предупреждением.';

  @override
  String get setupGuide => 'Инструкция по настройке';

  @override
  String get setupGuideD => 'Шаги настройки и что делать после неё';

  @override
  String get setupTitle => 'Настройка';

  @override
  String get setupLead =>
      'Одна настройка, около пяти минут, без компьютера. После неё каждый звонок записывается сам.';

  @override
  String get setupIntro =>
      'Android отдаёт звук звонка только своим средствам отладки, и настройка подключает к ним Call Recorder. Некоторые производители блокируют этот способ: пробный звонок в конце покажет, работает ли он на вашем телефоне.';

  @override
  String get setupIntroDone =>
      'После перезагрузки телефона Call Recorder подключается сам, как только телефон разблокирован и подключён к Wi-Fi.';

  @override
  String get legalNote =>
      'Во многих странах нельзя записывать разговор, не предупредив собеседника. Проверьте закон там, где вы живёте.';

  @override
  String get namesDiffer =>
      'На разных телефонах названия этих настроек могут немного отличаться.';

  @override
  String stepOf(int n, int total) {
    return 'Шаг $n из $total';
  }

  @override
  String get stepAuto => 'Телефон делает это сам';

  @override
  String get stepOptional => 'По желанию';

  @override
  String get s1Title => 'Включите раздел «Для разработчиков»';

  @override
  String get s1a =>
      'Нажмите кнопку ниже. Откроется страница «О телефоне» в настройках телефона.';

  @override
  String get s1b =>
      'Найдите строку «Номер сборки» и нажмите на неё семь раз, пока телефон не напишет «Вы стали разработчиком!». Телефон может спросить PIN-код.';

  @override
  String get s1c => 'Вернитесь на эту страницу кнопкой «Назад».';

  @override
  String get s1Hint =>
      'На некоторых телефонах «Номер сборки» находится на уровень глубже, в разделе «Сведения о ПО». На телефонах Xiaomi, Redmi и POCO вместо этого нажмите семь раз на «Версия ОС» (или «Версия MIUI»).';

  @override
  String get s1Button => 'Открыть «О телефоне»';

  @override
  String get s2Title => 'Подключитесь к Wi-Fi';

  @override
  String get s2Text =>
      'Настройка работает, только пока телефон подключён к Wi-Fi. Подойдёт любая сеть Wi-Fi. Мобильного интернета недостаточно.';

  @override
  String get s2Button => 'Открыть настройки Wi-Fi';

  @override
  String get s3Title => 'Включите отладку по Wi-Fi';

  @override
  String get s3a =>
      'Нажмите кнопку ниже. Откроется раздел «Для разработчиков».';

  @override
  String get s3b =>
      'Найдите строку «Отладка по Wi-Fi» и включите переключатель. Если список сам не перешёл к ней, прокрутите вниз: она находится в группе «Отладка», сразу под строкой «Отладка по USB». На некоторых телефонах она называется «Беспроводная отладка».';

  @override
  String get s3c =>
      'Если телефон спросит «Разрешить отладку по Wi-Fi в этой сети?», поставьте галочку «Всегда разрешать отладку в этой сети» и нажмите «Разрешить».';

  @override
  String get s3Button => 'Открыть «Для разработчиков»';

  @override
  String get s3CanToggle =>
      'Сейчас она выключена. Call Recorder может включить её сам.';

  @override
  String get s3Unknown =>
      'Этот телефон не сообщает приложению, включён ли переключатель. Когда включите его, нажмите «Включено, продолжить».';

  @override
  String get s3Confirm => 'Включено, продолжить';

  @override
  String get s4Title => 'Подключите Call Recorder к телефону';

  @override
  String get s4Done => 'Телефон доверяет Call Recorder.';

  @override
  String get s4Text =>
      'Телефон покажет код из шести цифр. Он вводится в уведомлении Call Recorder, потому что код исчезает, если уйти с его экрана.';

  @override
  String get s4Button => 'Начать подключение';

  @override
  String get s4a =>
      'Нажмите кнопку под этим списком. Откроется раздел «Для разработчиков».';

  @override
  String get s4b =>
      'Снова найдите строку «Отладка по Wi-Fi» и нажмите на эти слова. Нужно нажать на текст, а не на переключатель.';

  @override
  String get s4c =>
      'Нажмите «Подключить устройство с помощью кода подключения». Появится код из шести цифр. Оставайтесь на этом экране.';

  @override
  String get s4d =>
      'Потяните шторку уведомлений вниз от верхнего края экрана. В уведомлении Call Recorder нажмите «Ввести код», введите шесть цифр и отправьте. Если на клавиатуре нет цифр, переключите её клавишей «123» или «?123».';

  @override
  String get pairWaiting => 'Ожидание экрана с кодом…';

  @override
  String get pairFound => 'Экран с кодом открыт. Введите код в уведомлении.';

  @override
  String get pairBusy => 'Подключение…';

  @override
  String get notifOff =>
      'Уведомления выключены, поэтому уведомление для ввода кода не появится.';

  @override
  String get typeHere => 'Уведомление не появилось? Ввести код здесь';

  @override
  String get typeHide => 'Скрыть';

  @override
  String get typeHereHint =>
      'Код исчезает, если уйти с его экрана, поэтому это работает, только когда «Настройки» и Call Recorder открыты рядом в режиме разделения экрана.';

  @override
  String get pairingCode => 'Код подключения';

  @override
  String get port => 'Порт';

  @override
  String get portHelp => 'Число после двоеточия';

  @override
  String get pair => 'Подключить';

  @override
  String get s5Title => 'Запуск записи';

  @override
  String get s5Done =>
      'Запись работает сама, даже когда это приложение закрыто.';

  @override
  String get s5Waits =>
      'Запускается сама сразу после подключения. Здесь ничего делать не нужно.';

  @override
  String get s5Button => 'Запустить ещё раз';

  @override
  String get nextTitle => 'Осталось одно';

  @override
  String get nextTestTitle => 'Сделайте пробный звонок';

  @override
  String get nextTestText =>
      'Позвоните на любой номер и поговорите секунд двадцать. Одна короткая вибрация в начале означает, что запись началась. После завершения звонок появится в списке. Прослушайте его и проверьте, что хорошо слышно обоих собеседников. Если собеседника не слышно или слышно очень тихо, этот телефон блокирует такой способ, и приложение на нём работать не будет.';

  @override
  String get nextKeepTitle => 'Не дайте телефону закрывать приложение';

  @override
  String get keepHonor =>
      'Телефоны Honor и Huawei закрывают приложения, работающие в фоне. Нажмите кнопку ниже: откроется список «Запуск приложений». Найдите в нём Call Recorder, выключите «Автоматическое управление», затем включите «Автозапуск», «Косвенный запуск» и «Работа в фоновом режиме». Если откроется другая страница, этот список находится в Настройки → Приложения → Запуск приложений.';

  @override
  String get keepXiaomi =>
      'Телефоны Xiaomi закрывают приложения, работающие в фоне. Нажмите кнопку ниже, включите «Автозапуск», затем откройте «Контроль активности» и выберите «Нет ограничений».';

  @override
  String get keepSamsung =>
      'Телефоны Samsung усыпляют приложения, работающие в фоне. Нажмите кнопку ниже, откройте «Батарея» и выберите вариант без ограничений.';

  @override
  String get keepOther =>
      'Некоторые телефоны закрывают приложения, работающие в фоне. Нажмите кнопку ниже, откройте настройки батареи для приложения и выберите «Без ограничений». Если в телефоне есть переключатель «Автозапуск» для приложений, включите его для Call Recorder.';

  @override
  String get toRecordings => 'Перейти к записям';

  @override
  String get moreSteps => 'Чтобы закончить настройку';

  @override
  String get setupLater => 'Закончить позже';

  @override
  String get setupUnfinished => 'Настройка не закончена';

  @override
  String get setupContinue => 'Продолжить настройку';

  @override
  String get s7Why =>
      'Без этого телефон может через некоторое время закрыть Call Recorder. Звонки продолжат записываться, но значок состояния исчезнет, и приложение не сможет предупредить вас, если что-то пойдёт не так.';

  @override
  String get openAppLaunch => 'Открыть «Запуск приложений»';

  @override
  String get s7Skip => 'Пропустить этот шаг';

  @override
  String get stepReopen => 'Выполнить этот шаг';

  @override
  String get semSkipped => 'Пропущено';

  @override
  String get s7Done => 'Телефону указано не закрывать приложение.';

  @override
  String get s7Skipped =>
      'Пропущено. Если значок состояния когда-нибудь исчезнет, вернитесь к этому шагу.';

  @override
  String get s7Waits => 'Чтобы телефон не закрывал Call Recorder в фоне.';

  @override
  String get s8Title => 'Расшифровки звонков (по желанию)';

  @override
  String get s8Text =>
      'Call Recorder может записывать текстом то, что было сказано в каждом звонке. Тогда звонок можно прочитать и найти по любому слову, которое в нём прозвучало.';

  @override
  String s8What(int mb) {
    return 'Для этого приложению нужна модель речи: одна загрузка, $mb МБ.';
  }

  @override
  String s8Model(String name) {
    return 'Модель: $name';
  }

  @override
  String get s8Free => 'Бесплатно. Без учётной записи и без оплаты.';

  @override
  String get s8Private =>
      'Приватно. Текст создаётся на этом телефоне; ни запись, ни текст никуда не отправляются.';

  @override
  String get s8Optional =>
      'По желанию. Запись работает и без этого, а включить или выключить расшифровки можно позже в настройках.';

  @override
  String get s8Languages =>
      'Она понимает русский, английский, сербский и другие европейские языки и иногда ошибается, чаще всего в именах и числах.';

  @override
  String s8Button(int mb) {
    return 'Скачать $mb МБ';
  }

  @override
  String get s8Skip => 'Не сейчас';

  @override
  String get s8Done =>
      'Расшифровки включены. Текст звонка появляется примерно через минуту после него.';

  @override
  String get s8Skipped =>
      'Не скачано. Это можно сделать в любое время: Настройки → Расшифровки.';

  @override
  String get s8Waits =>
      'По желанию: текст ваших звонков, созданный на этом телефоне.';

  @override
  String get s9Title => 'Заметки о звонках (по желанию)';

  @override
  String get s9Text =>
      'Call Recorder может также прочитать каждую расшифровку и сделать короткие заметки: о чём был звонок, что важно запомнить, что нужно сделать и какие вопросы остались без ответа.';

  @override
  String s9What(int mb) {
    return 'Для этого приложению нужна вторая модель, языковая: одна загрузка, $mb МБ, лучше по Wi-Fi.';
  }

  @override
  String get s9Mistakes =>
      'Она может что-то пропустить или понять неверно. Всё важное проверяйте по записи. Во время работы телефон нагревается.';

  @override
  String get s9Done =>
      'Заметки включены. Они появляются после расшифровки звонка.';

  @override
  String get s9Skipped =>
      'Не скачано. Это можно сделать в любое время: Настройки → Заметки.';

  @override
  String get s9Waits =>
      'По желанию: тема, факты и дела из каждого звонка. Нужны расшифровки.';

  @override
  String get recordCalls => 'Записывать звонки';

  @override
  String get recordCallsD => 'Каждый звонок, автоматически';

  @override
  String get secCalls => 'Во время и после звонка';

  @override
  String get vibrate => 'Вибрация в начале записи';

  @override
  String get vibrateD =>
      'Одна короткая вибрация, когда начал поступать звук звонка';

  @override
  String get badge => 'Значок REC на экране звонка';

  @override
  String get badgeD => 'Не показывается, пока телефон заблокирован';

  @override
  String get confirmSaved => 'Подтверждать каждую запись';

  @override
  String get confirmSavedD => 'Тихое уведомление после завершения звонка';

  @override
  String get secAudio => 'Звук';

  @override
  String get stereo => 'Раздельные каналы';

  @override
  String get stereoD => 'Вы в одном ухе, собеседник в другом';

  @override
  String get stereoInfo =>
      'В звонке два голоса: ваш и собеседника.\n\nВключено: каждый голос хранится отдельно в том же файле. Так расшифровки лучше: каждый голос записывается текстом отдельно, видно, кто что сказал, и меньше теряется, когда говорят оба. В наушниках вы слышите себя в одном ухе, а собеседника в другом.\n\nВыключено: оба голоса смешаны вместе, как вы слышите их при разговоре. Файлы вдвое меньше, но в расшифровке не видно, кто говорил.\n\nЕсли не уверены, оставьте включённым. Применяется со следующего звонка.';

  @override
  String infoAbout(String name) {
    return 'Что это: $name';
  }

  @override
  String get quality => 'Качество';

  @override
  String get qualityInfo =>
      'Сколько подробностей звука сохраняется в файле. Чем их больше, тем чище звук и тем больше места он занимает.\n\nНизкое: 32 кбит в секунду на каждый голос, около 29 МБ за час разговора.\nОбычное: 64 кбит в секунду на каждый голос, около 58 МБ за час.\nВысокое: 96 кбит в секунду на каждый голос, около 86 МБ за час.\n\nЕсли «Раздельные каналы» выключены, файлы вдвое меньше.\n\nЕсли не уверены, оставьте «Обычное». Звук ограничивает сама телефонная линия, поэтому «Высокое» даёт лишь небольшую разницу. Уже записанные звонки не меняются.';

  @override
  String get qSmall => 'Низкое';

  @override
  String get qStandard => 'Обычное';

  @override
  String get qHigh => 'Высокое';

  @override
  String mbPerMinute(String mb) {
    return 'Около $mb МБ в минуту. Применяется со следующего звонка.';
  }

  @override
  String get secStorage => 'Хранение';

  @override
  String get deleteOld => 'Удалять старые записи';

  @override
  String get deleteOldD => 'Отмеченные записи не удаляются.';

  @override
  String get deleteOldAsk =>
      'Они старше выбранного срока. Вместе с ними удаляются расшифровки и заметки, вернуть их нельзя. Дальше записи такого возраста будут удаляться сами.';

  @override
  String get never => 'Никогда';

  @override
  String get after30 => 'Через 30 дней';

  @override
  String get after90 => 'Через 90 дней';

  @override
  String get afterYear => 'Через год';

  @override
  String get folder => 'Папка';

  @override
  String get backupAll => 'Сохранить копию всего';

  @override
  String get backupAllD =>
      'Все записи, расшифровки, заметки и отметки в одном файле.';

  @override
  String backupLast(String date) {
    return 'Последняя копия: $date.';
  }

  @override
  String get backupNever => 'Копия ещё не делалась.';

  @override
  String backupRunning(int done, int total) {
    return 'Сохранение копии… $done из $total';
  }

  @override
  String backupDone(int n) {
    return 'Копия сохранена. Записей в ней: $n.';
  }

  @override
  String get backupFailed =>
      'Копия не сохранена. Проверьте, хватает ли свободного места, и попробуйте ещё раз.';

  @override
  String get restore => 'Восстановить из копии';

  @override
  String get restoreD =>
      'Добавляет звонки из файла копии на этот телефон. Ничего не удаляется.';

  @override
  String restoreRunning(int done) {
    return 'Чтение копии… $done';
  }

  @override
  String restoreDone(int added, int skipped) {
    return 'Добавлено записей: $added. Уже были на телефоне: $skipped.';
  }

  @override
  String get restoreNotBackup =>
      'Этот файл — не копия Call Recorder. Ничего не изменено.';

  @override
  String get restoreFailed =>
      'Копию не удалось прочитать до конца. То, что успело добавиться, осталось.';

  @override
  String get secText => 'Расшифровки';

  @override
  String get textOn => 'Расшифровывать звонки';

  @override
  String get textOnD => 'На этом телефоне, после каждого звонка';

  @override
  String get speechModel => 'Модель речи';

  @override
  String speechMissing(int mb) {
    return 'Не скачана. $mb МБ, один раз.';
  }

  @override
  String speechDownloading(int done, int total) {
    return 'Скачивание… $done из $total МБ';
  }

  @override
  String get speechChecking => 'Проверка файлов…';

  @override
  String get speechReady => 'На этом телефоне. Работает без интернета.';

  @override
  String get speechFailedNetwork =>
      'Скачивание остановилось. Проверьте связь и попробуйте ещё раз: оно продолжится с того же места.';

  @override
  String get speechFailedSpace =>
      'Не хватает свободного места. Модель речи занимает 700 МБ.';

  @override
  String get speechFailedDamaged =>
      'Файл пришёл повреждённым и был удалён. Попробуйте ещё раз.';

  @override
  String get speechUnsupported =>
      'Этот телефон не может запустить модель речи.';

  @override
  String get speechAskTitle => 'Скачать модель речи?';

  @override
  String speechAskText(int mb) {
    return 'Расшифровки делаются на этом телефоне, и ничего никуда не отправляется. Для этого один раз скачивается модель речи: $mb МБ, лучше по Wi-Fi. Она понимает английский, сербский и русский. Она ошибается, и чаще при плохой связи.';
  }

  @override
  String get download => 'Скачать';

  @override
  String get speechDeleteTitle => 'Удалить модель речи?';

  @override
  String get speechDeleteText =>
      'Новые звонки не будут расшифровываться. Уже готовые расшифровки останутся.';

  @override
  String textOlder(int n) {
    return 'Звонков без расшифровки: $n';
  }

  @override
  String get textOlderD => 'Звонки, записанные до включения расшифровок';

  @override
  String get textOlderDo => 'Расшифровать';

  @override
  String textWaiting(int n) {
    return 'Идёт расшифровка. Осталось звонков: $n';
  }

  @override
  String textWorking(int percent) {
    return 'Расшифровка… $percent %';
  }

  @override
  String get textTitle => 'Расшифровка';

  @override
  String get textNote => 'Расшифровано на этом телефоне. Возможны ошибки.';

  @override
  String get textNone => 'В этом звонке не найдено речи.';

  @override
  String get textNotYet => 'У этого звонка пока нет расшифровки.';

  @override
  String get textFailed => 'Этот звонок не удалось расшифровать.';

  @override
  String get textRetry => 'Попробовать ещё раз';

  @override
  String get textDo => 'Расшифровать этот звонок';

  @override
  String busyStep(Object n, Object what) {
    return '$n из 2 · $what';
  }

  @override
  String get readyText => 'Расшифровка готова';

  @override
  String get readyBoth => 'Расшифровка и заметки готовы';

  @override
  String get textQueued => 'Ждёт своей очереди…';

  @override
  String get textOff =>
      'Расшифровки ещё не настроены. Их делает на этом телефоне модель речи, которая скачивается один раз.';

  @override
  String get textAgain => 'Расшифровать заново';

  @override
  String get textAgainAsk => 'Расшифровать этот звонок заново?';

  @override
  String get textAgainWarning =>
      'Расшифровка и заметки этого звонка удалятся и будут написаны заново. Это займёт около минуты.';

  @override
  String get textYou => 'Вы';

  @override
  String get textOther => 'Собеседник';

  @override
  String get textSetUp => 'Настроить расшифровки';

  @override
  String get textFollow => 'К текущей фразе';

  @override
  String get textCopy => 'Скопировать расшифровку';

  @override
  String get textCopied => 'Расшифровка скопирована';

  @override
  String get secNotes => 'Заметки';

  @override
  String get notesOn => 'Делать заметки о звонках';

  @override
  String get notesOnD =>
      'Тема, факты, дела и открытые вопросы, на этом телефоне, после каждой расшифровки';

  @override
  String get notesModel => 'Языковая модель';

  @override
  String get notesNeedText =>
      'Заметки делаются по расшифровкам. Для новых звонков включите и «Расшифровывать звонки».';

  @override
  String get notesUnsupported =>
      'Этот телефон не может запустить языковую модель. Ей нужно не меньше 6 ГБ памяти.';

  @override
  String get notesFailedSpace =>
      'Не хватает свободного места. Языковая модель занимает 2,5 ГБ.';

  @override
  String get notesAskTitle => 'Скачать языковую модель?';

  @override
  String notesAskText(int mb) {
    return 'Заметки делаются на этом телефоне, и ничего никуда не отправляется. Для этого один раз скачивается языковая модель: $mb МБ, лучше по Wi-Fi. Это бесплатно. Она может что-то пропустить или понять неверно.';
  }

  @override
  String get notesDeleteTitle => 'Удалить языковую модель?';

  @override
  String get notesDeleteText =>
      'Для новых звонков заметок не будет. Уже готовые заметки останутся.';

  @override
  String notesOlder(int n) {
    return 'Расшифровок без заметок: $n';
  }

  @override
  String get notesOlderD =>
      'Телефон сильно нагружается и нагревается. Лучше делать это на зарядке.';

  @override
  String get notesDo => 'Сделать заметки';

  @override
  String notesWaiting(int n) {
    return 'Делаются заметки. Осталось звонков: $n';
  }

  @override
  String get notesWorking => 'Делаются заметки…';

  @override
  String get notesTitle => 'Заметки';

  @override
  String get notesFacts => 'Факты';

  @override
  String get notesTodo => 'Сделать';

  @override
  String get notesOpen => 'Осталось без ответа';

  @override
  String get notesNote =>
      'Сделано на этом телефоне языковой моделью. Всё важное проверяйте по записи.';

  @override
  String get notesNone => 'В этом звонке сказано слишком мало для заметок.';

  @override
  String get notesFailed => 'Не удалось сделать заметки об этом звонке.';

  @override
  String get notesSetUp => 'Настроить заметки';

  @override
  String get notesOffer =>
      'По этой расшифровке можно записать тему, факты и дела.';

  @override
  String get notesCopy => 'Скопировать заметки';

  @override
  String get notesCopied => 'Заметки скопированы';

  @override
  String get searchHintText => 'Имя, номер или слова из звонка';

  @override
  String backupFileName(String date) {
    return 'Call Recorder копия $date';
  }

  @override
  String get internalStorage => 'Внутренняя память';

  @override
  String get secApp => 'Приложение';

  @override
  String get version => 'Версия';

  @override
  String get updateCheck => 'Проверить обновления';

  @override
  String updateHave(Object version) {
    return 'Версия $version';
  }

  @override
  String get updateChecking => 'Проверка…';

  @override
  String get updateLatest => 'У вас последняя версия';

  @override
  String get updateCant =>
      'Сейчас проверить не удаётся. Проверьте подключение к интернету.';

  @override
  String get updateAuto => 'Искать новые версии автоматически';

  @override
  String get updateAutoD =>
      'Спрашивает GitHub, а с кодом и хранилище обновлений, когда вы открываете приложение. О вас и ваших звонках ничего не отправляется';

  @override
  String get updateCode => 'Код обновлений';

  @override
  String get updateCodeNone =>
      'Не введён. Скоро обновления будут приходить только с ним';

  @override
  String get updateCodeOn => 'Введён. Обновления приходят с ним';

  @override
  String get updateCodeOld => 'Этот код больше не действует. Попросите новый';

  @override
  String get updateCodeAsk =>
      'Введите код, который вам прислал тот, кто дал приложение. Скоро обновления будут приходить только с ним.';

  @override
  String get updateCodeSave => 'Сохранить';

  @override
  String get updateCodeShape => 'В коде 16 букв и цифр';

  @override
  String get updateCodeWrong =>
      'Этот код не подходит. Уточните его у того, кто дал вам приложение';

  @override
  String get updateCodeOffline => 'Нет соединения. Попробуйте ещё раз';

  @override
  String get updateCodeAccepted => 'Код принят';

  @override
  String get updateCodeHint =>
      'Введите код обновлений, чтобы и дальше получать обновления';

  @override
  String get updateCodeEnter => 'Ввести код';

  @override
  String get updateTitle => 'Обновить Call Recorder?';

  @override
  String get updatingTitle => 'Обновление Call Recorder';

  @override
  String updateText(Object next, Object now) {
    return 'Доступна версия $next. У вас $now. Записи и настройки останутся.';
  }

  @override
  String get updateNews => 'Что нового';

  @override
  String get updateYes => 'Обновить';

  @override
  String get updateNo => 'Не сейчас';

  @override
  String updateBytes(Object done, Object total) {
    return '$done из $total МБ';
  }

  @override
  String get updateWaiting =>
      'Ждём, пока закончится звонок или его расшифровка…';

  @override
  String get updateInstalling =>
      'Если Android спросит, подтвердите обновление. Call Recorder закроется на время обновления. Если он не откроется сам, откройте его.';

  @override
  String get updateFailed =>
      'Обновить не удалось. Ничего не изменилось, завтра Call Recorder предложит обновление ещё раз.';

  @override
  String get actionDebugging => 'Включить отладку по Wi-Fi';

  @override
  String get actionPairAgain => 'Подключить заново';

  @override
  String get actionOpenSetup => 'Открыть настройку';

  @override
  String get cardSetupTitle => 'Настройте запись';

  @override
  String get notifTitle => 'Сначала разрешите уведомления';

  @override
  String get notifText =>
      'Пока вы в настройках телефона, Call Recorder показывает в уведомлении, что нажать дальше. Код подключения тоже вводится в уведомлении.';

  @override
  String get whatChanges => 'Что это меняет в телефоне?';

  @override
  String get whatChangesText =>
      'Настройка включает две настройки телефона: раздел «Для разработчиков» и в нём «Отладка по Wi-Fi». Call Recorder подключается к ним изнутри телефона, чтобы запустить запись, и даёт себе нужные разрешения, в том числе на установку своих обновлений. Чтобы всё вернуть, удалите Call Recorder, выключите раздел «Для разработчиков» в настройках телефона и перезагрузите телефон.';

  @override
  String get s6Waiting => 'Ожидание первого звонка…';

  @override
  String get s6Done => 'Первый звонок записан.';

  @override
  String get s6Skipped => 'Пропущено.';

  @override
  String get s6Skip => 'Пропустить пробный звонок';

  @override
  String get s6Waits =>
      'Один звонок покажет, работает ли запись на этом телефоне.';

  @override
  String get doneTitle => 'Запись включена';

  @override
  String get doneText =>
      'С этого момента каждый звонок записывается автоматически.';

  @override
  String get keepDone => 'Это сделано';

  @override
  String get stepsDone => 'Настройка по шагам';

  @override
  String selectedCount(int n) {
    return 'Выбрано: $n';
  }

  @override
  String deleteManyTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Удалить $n записи?',
      many: 'Удалить $n записей?',
      few: 'Удалить $n записи?',
      one: 'Удалить $n запись?',
    );
    return '$_temp0';
  }

  @override
  String get permsAllOk => 'Все пять разрешений выданы';

  @override
  String get permsAllOkD =>
      'Уведомления, доступ к файлам, журнал звонков, поверх других приложений, батарея.';

  @override
  String get permsShow => 'Показать';

  @override
  String get undoSetup => 'Отменить настройку';

  @override
  String get undoSetupD => 'Как всё выключить обратно';

  @override
  String get undoText =>
      'Чтобы отменить настройку, удалите Call Recorder, выключите раздел «Для разработчиков» в настройках телефона и перезагрузите телефон. Чтобы только приостановить запись, выключите «Записывать звонки» вверху этой страницы.';
}
