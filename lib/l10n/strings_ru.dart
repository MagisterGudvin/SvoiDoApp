// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class StringsRu extends Strings {
  StringsRu([String locale = 'ru']) : super(locale);

  @override
  String get selectTaskHint => 'Выберите задачу в списке';

  @override
  String get taskCompleted => 'Задача выполнена';

  @override
  String get tasksCompleted => 'Задачи выполнены';

  @override
  String get recoveryHint =>
      'Восстановите задачи из копии, сделанной перед обменом с Диском.';

  @override
  String get appearanceHint => 'Тема, фон, цвета и вкладки списков.';

  @override
  String get languageHint => 'Меняет язык меню и команд приложения.';

  @override
  String get transferHint => 'Перенесите задачи из файла или сохраните копию.';

  @override
  String get smartHint =>
      'Предлагать дату и время из названия, например «завтра в 9:00».';

  @override
  String get keepListHint => 'Добавлять следующую задачу в тот же список.';

  @override
  String get reviewHintSettings =>
      'В «Моём дне» с 5:00 до 12:00 показывать утренний план, с 18:00 до полуночи — итоги дня.';

  @override
  String get reviewChanged =>
      'День или задачи изменились. Проверьте список перед переносом.';

  @override
  String get partTimesHint =>
      'Укажите, какое время подставлять для слов «утром», «днём», «вечером» и «ночью».';

  @override
  String get dataHint => 'Посмотрите статистику задач и объём данных.';

  @override
  String get widgetListHint =>
      'Выберите список для задач, добавленных через виджет.';

  @override
  String get privacyHint =>
      'Узнайте, где хранятся данные и что передаётся при синхронизации.';

  @override
  String get tasksTitle => 'Задачи';

  @override
  String get calendarTitle => 'Календарь';

  @override
  String get allTab => 'Все';

  @override
  String get tabsTitle => 'Вкладки и списки';

  @override
  String get tabsOrder => 'Изменить порядок';

  @override
  String get tabsPin => 'Закрепить';

  @override
  String get tabsUnpin => 'Открепить';

  @override
  String get tabRename => 'Переименовать';

  @override
  String get tabIcon => 'Иконка и цвет';

  @override
  String get tabCounts => 'Счётчики задач';

  @override
  String get tabIcons => 'Иконки вкладок';

  @override
  String get tabStart => 'Стартовая вкладка';

  @override
  String get tabRecent => 'Последняя открытая';

  @override
  String get tabShow => 'Показать вкладку';

  @override
  String get tabHide => 'Скрыть вкладку';

  @override
  String get findList => 'Поиск списков';

  @override
  String get listsMenu => 'Управление списками';

  @override
  String get autoCopies => 'Автоматические копии';

  @override
  String get autoExplain =>
      'Раз в сутки Android сохранит обычный JSON без пароля в выбранной локальной папке. В копию входят задачи, списки, шаги и вложения, включая корзину. Лимит — 16 МБ. Старые неизменённые автокопии в этой папке удаляются только после проверки новой. Ручные копии сохраняются.';

  @override
  String get autoKeep => 'Сколько копий хранить';

  @override
  String get autoSelect => 'Выбрать папку и включить';

  @override
  String get autoDisable => 'Отключить без удаления файлов';

  @override
  String get autoFailed =>
      'Не удалось завершить копирование. Проверьте доступ к папке, свободное место и размер копии.';

  @override
  String get autoPending => 'Первая копия запланирована';

  @override
  String get autoOff => 'Автоматические копии выключены';

  @override
  String get taskTimer => 'Таймер задачи';

  @override
  String get startExecution => 'Начать выполнение';

  @override
  String timerLocal(Object n) {
    return 'На этом устройстве · $n мин';
  }

  @override
  String get taskDuration => 'Оценка времени';

  @override
  String get localEstimate =>
      'Только на этом устройстве. Пустое поле снимает оценку.';

  @override
  String durationSum(Object h, Object m) {
    return 'Примерно $h ч $m мин';
  }

  @override
  String timeCoverage(Object count, Object total) {
    return 'С оценкой — $count из $total';
  }

  @override
  String get noEstimate => 'Время не указано';

  @override
  String get completedHere => 'Выполнено на этом устройстве';

  @override
  String get historyScope =>
      'С версии 0.17. Учитывается последняя местная отметка для каждой выполненной задачи вне корзины.';

  @override
  String get thisWeekStats => 'За текущую неделю';

  @override
  String get thisMonthStats => 'За текущий месяц';

  @override
  String get weekTrend => 'Последние 7 дней';

  @override
  String get syncDate => 'Последняя успешная синхронизация';

  @override
  String get clearOldViews => 'Очистить копии для просмотра старше суток';

  @override
  String get viewsCleared => 'Старые временные копии удалены';

  @override
  String get viewsFailed => 'Не удалось очистить все временные копии';

  @override
  String get backupDate => 'Последняя копия, сохранённая на этом устройстве';

  @override
  String get taskStats => 'Статистика';

  @override
  String get openByList => 'Активные задачи по спискам';

  @override
  String get lateCount => 'Просроченные';

  @override
  String get diskPaired => 'Рабочая область связана с Диском';

  @override
  String get diskLocal => 'Рабочая область на устройстве';

  @override
  String get partTimes => 'Время для подсказок';

  @override
  String get partMorning => 'Утро';

  @override
  String get partAfternoon => 'День';

  @override
  String get partEvening => 'Вечер';

  @override
  String get partNight => 'Ночь';

  @override
  String get sessionSaved => 'Задачи созданы';

  @override
  String get csvExternal => 'CSV из другого приложения';

  @override
  String get csvHint =>
      'До 5000 строк с заголовками в UTF-8. Разделитель — запятая, точка с запятой или табуляция. Для списков из файла будут созданы отдельные списки.';

  @override
  String get csvIgnore => 'Пропустить';

  @override
  String get csvInvalid =>
      'Проверьте столбцы CSV. Используйте дату ГГГГ-ММ-ДД или ДД.ММ.ГГГГ, время ЧЧ:ММ и значения «да» или «нет».';

  @override
  String get oneTask => 'Одно дело';

  @override
  String get focusStart => 'Начать';

  @override
  String get focusPause => 'Пауза';

  @override
  String get focusContinue => 'Продолжить';

  @override
  String get focusStop => 'Завершить таймер';

  @override
  String get focusNext => 'Следующее дело';

  @override
  String get focusLater => 'Отложить до завтра';

  @override
  String get stopwatch => 'Секундомер';

  @override
  String get focusBreak => 'Перерыв';

  @override
  String get focusMinutes => 'Минуты (1–1440)';

  @override
  String get focusOther => 'Уже идёт другое дело';

  @override
  String get focusEnd => 'Время вышло';

  @override
  String get reviewDay => 'Утренний план и вечерний обзор';

  @override
  String get planMorning => 'Составить план дня';

  @override
  String get moveTomorrow => 'В план на завтра';

  @override
  String get dayProgress => 'Выполнено';

  @override
  String get reviewHint => 'Сроки и напоминания не изменятся.';

  @override
  String get beforeLunch => 'До полудня';

  @override
  String get quickWidget => 'Виджет «Новая задача»';

  @override
  String get quickWidgetHelp =>
      'Добавьте виджет «Новая задача» на главный экран Android, затем выберите для него список здесь.';

  @override
  String get protectedBackup => 'Копия с паролем';

  @override
  String get backupPassword => 'Пароль';

  @override
  String get confirmBackupPassword => 'Повторите пароль';

  @override
  String get backupWarning =>
      'От 12 до 512 символов. Если потеряете пароль, восстановить копию не получится. Требуется Android 8 или новее.';

  @override
  String get unlockBackup => 'Открыть копию';

  @override
  String get badPassword =>
      'Не удалось открыть копию. Проверьте пароль, версию файла и его целостность.';

  @override
  String get backupUnsupported =>
      'Для защищённых копий требуется Android 8 или новее.';

  @override
  String get backupSafety =>
      'Перед импортом рекомендуем сохранить текущую резервную копию.';

  @override
  String get importText => 'Текст и Markdown';

  @override
  String get readClipboard => 'Из буфера обмена';

  @override
  String get textLimit =>
      'До 500 строк по 500 символов, UTF-8. Выберите строки перед добавлением.';

  @override
  String get badText =>
      'Проверьте кодировку и длину списка. Нужен непустой текст UTF-8 до 500 строк и 1 МБ.';

  @override
  String get saveBatch => 'Создать задачи';

  @override
  String get dataLists => 'Списки';

  @override
  String get dataSteps => 'Шаги';

  @override
  String get dataDb => 'База SQLite';

  @override
  String get dataPhotos => 'Фотографии фонов';

  @override
  String get dataCache => 'Временные файлы';

  @override
  String get reasonLate => 'Срок прошёл';

  @override
  String get reasonDue => 'Срок сегодня';

  @override
  String get reasonYesterday => 'Вчера в плане';

  @override
  String get reasonRepeat => 'Повторяется';

  @override
  String get reasonOpen => 'Без срока';

  @override
  String get myDataTitle => 'Мои данные';

  @override
  String get dataTasks => 'Активные задачи';

  @override
  String get dataDone => 'Выполнено';

  @override
  String get dataFiles => 'Вложения';

  @override
  String get dataNotes => 'Заметки';

  @override
  String get dataDeleted => 'Корзина';

  @override
  String get smartInput => 'Подсказки при вводе';

  @override
  String get keepList => 'Сохранять список при быстром добавлении';

  @override
  String get pasteList => 'Вставить список';

  @override
  String get separateTasks => 'Отдельные задачи';

  @override
  String get singleNote => 'Одна задача с заметкой';

  @override
  String get withSteps => 'Задача с шагами';

  @override
  String get repeatedLine => 'Повтор строки';

  @override
  String get checkAppUpdate => 'Проверить обновления';

  @override
  String get updatePolicy => 'Автозагрузка в безлимитной сети.';

  @override
  String get verifyingUpdate => 'Проверка обновления…';

  @override
  String get appCurrent => 'Новых версий нет';

  @override
  String get updateAvailable => 'Доступно обновление';

  @override
  String get updateReady => 'Обновление готово';

  @override
  String get updateLater => 'Позже';

  @override
  String updateSize(int mb) {
    return '$mb МБ';
  }

  @override
  String get downloadUpdate => 'Скачать';

  @override
  String get downloadingUpdate => 'Скачиваем обновление SvoiDo…';

  @override
  String get installUpdate => 'Установить';

  @override
  String get installNotice =>
      'Сохраните открытые изменения. Android запросит подтверждение установки.';

  @override
  String get allowInstaller =>
      'Разрешите установку из SvoiDo в настройках Android, затем нажмите «Установить» ещё раз.';

  @override
  String get updateRejected => 'Проверка APK не пройдена. Установка отменена.';

  @override
  String get updateFailed =>
      'Не удалось обновить приложение. Проверьте сеть и свободное место, затем повторите попытку.';

  @override
  String get navLists => 'Списки';

  @override
  String get navPlan => 'План';

  @override
  String get editTask => 'Редактировать задачу';

  @override
  String get reminderTime => 'Время';

  @override
  String undoClock(int seconds) {
    return 'Отменить можно ещё $seconds сек.';
  }

  @override
  String listTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count задачи',
      many: '$count задач',
      few: '$count задачи',
      one: '$count задача',
    );
    return '$_temp0';
  }

  @override
  String get msTitle => 'Перенос из Microsoft To Do';

  @override
  String get msHelp =>
      'Выберите JSON из скрипта export-todo.ps1. Списки можно выбрать до переноса.';

  @override
  String get msChoose => 'Выберите списки';

  @override
  String get msAll => 'Все списки';

  @override
  String get msReview => 'Проверить';

  @override
  String msCount(Object count) {
    return 'Задач в списке — $count';
  }

  @override
  String get msFields =>
      'Сохранятся заголовки, заметки, сроки, важность, выполнение и шаги. Разметка HTML останется текстом. Вложения, повторы, напоминания и «Мой день» не переносятся.';

  @override
  String get msNotice =>
      'Существующие записи не изменятся. Новые задачи попадут в очередь синхронизации SvoiDo. В Microsoft To Do ничего не изменится.';

  @override
  String get msInvalid =>
      'Не удалось проверить выгрузку Microsoft To Do. Выберите полный JSON из export-todo.ps1. Названия списков должны быть не длиннее 160 символов, задач и шагов — 500.';

  @override
  String get importFailed => 'Не удалось записать данные. Изменения отменены.';

  @override
  String get sharePreview => 'Создать задачу из текста';

  @override
  String get sharedSaved => 'Задача создана';

  @override
  String get shareInvalid =>
      'Выберите текст или ссылку до 32 000 символов без вложений.';

  @override
  String get widgetSetup => 'Откройте SvoiDo и выберите профиль';

  @override
  String get bytesUnit => 'Б';

  @override
  String get kiloUnit => 'КБ';

  @override
  String get megaUnit => 'МБ';

  @override
  String get attachmentHeader => 'Вложения';

  @override
  String get addFile => 'Прикрепить файл';

  @override
  String get attachmentLocal =>
      'До 5 МБ на файл. Вложения сохраняются сразу на устройстве и входят в JSON-копию. На Яндекс Диск они не отправляются.';

  @override
  String get fileOpen => 'Открыть файл';

  @override
  String get fileSave => 'Сохранить копию';

  @override
  String get fileDelete => 'Удалить вложение?';

  @override
  String get fileDeleteHint => 'Исходный файл останется на месте.';

  @override
  String get fileError =>
      'Не удалось прочитать или сохранить файл. Проверьте формат и свободное место.';

  @override
  String get fileExists => 'Этот файл уже прикреплён.';

  @override
  String get fileBig => 'Вложение должно быть не больше 5 МБ.';

  @override
  String get fileViewer =>
      'Нет приложения для открытия файла. Можно сохранить копию.';

  @override
  String get fileSaved => 'Файл сохранён';

  @override
  String get dataTransfer => 'Импорт и экспорт';

  @override
  String get fileBackup => 'Резервная копия JSON';

  @override
  String get backupHelp =>
      'Группы, списки, задачи, шаги и вложения, включая корзину. Без профиля, настроек и токенов.';

  @override
  String get fileCsv => 'Экспорт в CSV';

  @override
  String get csvHelp =>
      'Таблица для редактирования. Вложения не включаются. Для обратного импорта сохраните заголовки и идентификаторы.';

  @override
  String get fileImport => 'Импорт из файла';

  @override
  String get importHelp =>
      'JSON или CSV из SvoiDo. Перед добавлением можно проверить состав.';

  @override
  String get filePrivacy =>
      'Обычные JSON и CSV не зашифрованы. Сохраняйте их в надёжном месте. Размер копии до 16 МБ.';

  @override
  String get importPreview => 'Что будет добавлено';

  @override
  String importSummary(
    Object files,
    Object groups,
    Object lists,
    Object skipped,
    Object steps,
    Object tasks,
  ) {
    return 'Группы — $groups\nСписки — $lists\nЗадачи — $tasks\nШаги — $steps\nВложения — $files\nПропущено дубликатов — $skipped';
  }

  @override
  String get importNotice =>
      'Текущие записи сохранятся. Напоминания и повторы из файла будут активны. Новые задачи попадут в очередь синхронизации.';

  @override
  String get importNow => 'Добавить записи';

  @override
  String importComplete(Object count) {
    return 'Добавлено записей — $count';
  }

  @override
  String get importInvalid =>
      'Не удалось проверить файл SvoiDo. Данные не изменены.';

  @override
  String get importLimit =>
      'Лимит файла — 16 МБ и 50 000 записей. Для переноса без вложений выберите CSV.';

  @override
  String get importAgain => 'Данные изменились. Выберите файл заново.';

  @override
  String get automaticSync => 'Автосинхронизация';

  @override
  String get autoHelp =>
      'Примерно каждые 15 минут. Android может отложить запуск.';

  @override
  String get autoFirst => 'Сначала подтвердите первый ручной обмен.';

  @override
  String get wifiOnly => 'Только по Wi‑Fi';

  @override
  String get wifiHelp => 'Для ручного и фонового обмена задачами';

  @override
  String get wifiWait =>
      'Для обмена подключитесь к Wi-Fi с доступом в интернет.';

  @override
  String get syncRunning => 'Обмен уже выполняется. Попробуйте позже.';

  @override
  String get autoOk => 'Последний фоновый обмен завершён';

  @override
  String get autoFail =>
      'Не удалось выполнить фоновый обмен. Проверьте подключение и аккаунт.';

  @override
  String get localData => 'Данные на устройстве';

  @override
  String get diskSettings => 'Аккаунт и синхронизация';

  @override
  String get recoveryTitle => 'Копия до синхронизации';

  @override
  String get recoverGroup => 'Восстановлено из копии';

  @override
  String get recoveryEmpty =>
      'Копия создаётся при первом объединении с Диском. Сейчас нет данных для восстановления.';

  @override
  String get recoveryDone =>
      'Копии уже добавлены в группу «Восстановлено из копии».';

  @override
  String get recoveryError =>
      'Не удалось восстановить копию. Текущие данные сохранены.';

  @override
  String get recoveryHelp =>
      'Будет создана отдельная группа. Текущие задачи сохранятся. Корзина, напоминания, повторы и отметки «Мой день» не переносятся. Новые копии попадут в очередь синхронизации.';

  @override
  String recoveryCount(Object steps, Object tasks) {
    return 'Задач — $tasks, шагов — $steps.';
  }

  @override
  String get recoverCopies => 'Добавить копии';

  @override
  String syncPending(Object count) {
    return 'В очереди записей — $count';
  }

  @override
  String get syncFull =>
      'Недостаточно места на Диске. Изменения остались в очереди.';

  @override
  String get syncRate =>
      'Диск временно ограничил запросы. Повторите синхронизацию позже.';

  @override
  String get syncInvalid =>
      'Журнал неполный, повреждён или превышает лимит. Синхронизация остановлена.';

  @override
  String get syncWrong =>
      'Эти задачи привязаны к другому Яндекс ID. Войдите в исходный аккаунт.';

  @override
  String syncResult(Object received, Object sent) {
    return 'Отправлено записей журнала — $sent, получено — $received.';
  }

  @override
  String syncConfirm(Object lists, Object tasks) {
    return 'Задач на устройстве — $tasks, списков — $lists. Учтена корзина. Журнал изменений, включая заметки и удалённые записи, будет сохранён на Яндекс Диске без сквозного шифрования. Данные этого устройства будут привязаны к выбранному аккаунту. Выход не снимет привязку.';
  }

  @override
  String get syncTitle => 'Объединить задачи?';

  @override
  String get mergeAction => 'Объединить';

  @override
  String get syncNowShort => 'Начать обмен';

  @override
  String get autoSyncShort => 'Фоновый обмен';

  @override
  String get syncNow => 'Синхронизировать';

  @override
  String get authTimeout =>
      'Время ожидания истекло. Повторите попытку или продолжите без входа.';

  @override
  String get accountIntro =>
      'Подключите Яндекс ID. Первый обмен задачами запускается вручную.';

  @override
  String get accountConnected => 'Яндекс ID подключён';

  @override
  String get accountLocal =>
      'Проверка запрашивает только сведения о папке. Синхронизация объединяет списки, задачи и шаги на ваших устройствах.';

  @override
  String get diskListingFailed => 'Не удалось получить список файлов на Диске.';

  @override
  String get diskDownloadFailed => 'Не удалось скачать изменения.';

  @override
  String get diskUploadFailed => 'Не удалось отправить изменения.';

  @override
  String get diskFolderMissing =>
      'Папка приложения не найдена. Проверьте доступ к Диску и разрешение на папку приложения в Яндекс ID.';

  @override
  String get diskFileMissing =>
      'Не найден файл обмена или папка приложения. Проверьте папку на Диске перед повтором.';

  @override
  String get diskLocked =>
      'Диск временно доступен только для чтения. Повторите обмен позже.';

  @override
  String get diskRequest => 'Диск отклонил запрос.';

  @override
  String get diskResponse =>
      'Не удалось прочитать ответ Диска. Обмен остановлен.';

  @override
  String get diskConflict =>
      'Конфликт на Диске. Проверьте папку приложения и повторите обмен.';

  @override
  String get diskUnavailable =>
      'Диск временно недоступен. Повторите попытку позже.';

  @override
  String get diskCheck => 'Проверить доступ к Диску';

  @override
  String get diskOk => 'Папка приложения доступна';

  @override
  String get accountExit => 'Выйти на этом устройстве';

  @override
  String get accountExpired => 'Доступ истёк или отозван. Войдите снова.';

  @override
  String get accountNetwork =>
      'Не удалось связаться с Яндексом. Проверьте подключение к сети.';

  @override
  String get accountDenied =>
      'Нет разрешения на доступ. Проверьте права приложения в Яндекс ID.';

  @override
  String get accountError => 'Не удалось выполнить запрос. Попробуйте ещё раз.';

  @override
  String get accountStorage =>
      'Не удалось открыть защищённое хранилище. Можно выйти и войти снова.';

  @override
  String get accountRetry => 'Повторить проверку';

  @override
  String get accountCancelled => 'Вход отменён';

  @override
  String get separateStyles => 'Раздельное оформление';

  @override
  String get separateHelp =>
      'Свои цвета, фон и прозрачность для каждой темы. При отключении выбранный вариант применится к обеим темам.';

  @override
  String get lightStyle => 'Светлый вариант';

  @override
  String get darkStyle => 'Тёмный вариант';

  @override
  String get iconSet => 'Значки';

  @override
  String get emojiSet => 'Эмодзи';

  @override
  String get iconSearch => 'Поиск значков и эмодзи';

  @override
  String get iconDefault => 'Стандартный значок';

  @override
  String get iconAll => 'Все';

  @override
  String get iconTint => 'Цвет значка';

  @override
  String get iconHomeGroup => 'Дом';

  @override
  String get iconWorkGroup => 'Работа и учёба';

  @override
  String get iconShopGroup => 'Покупки';

  @override
  String get iconTripGroup => 'Поездки';

  @override
  String get iconLifeGroup => 'Увлечения';

  @override
  String get iconUseEmoji => 'Выбрать этот эмодзи';

  @override
  String get fontSizeLabel => 'Размер текста';

  @override
  String get rowDensity => 'Плотность списков';

  @override
  String get tightRows => 'Плотно';

  @override
  String get normalRows => 'Обычно';

  @override
  String get roomyRows => 'Свободно';

  @override
  String get textHelp => 'Размер текста меняется относительно системного.';

  @override
  String get glyphHome => 'Дом';

  @override
  String get glyphKitchen => 'Кухня';

  @override
  String get glyphPet => 'Питомцы';

  @override
  String get glyphPlants => 'Растения';

  @override
  String get glyphFamily => 'Семья';

  @override
  String get glyphClean => 'Уборка';

  @override
  String get glyphWork => 'Работа';

  @override
  String get glyphRocket => 'Проекты';

  @override
  String get glyphSchool => 'Школа';

  @override
  String get glyphBooks => 'Книги';

  @override
  String get glyphCode => 'Код';

  @override
  String get glyphIdea => 'Идеи';

  @override
  String get glyphCart => 'Покупки';

  @override
  String get glyphBill => 'Счета';

  @override
  String get glyphGift => 'Подарки';

  @override
  String get glyphWallet => 'Бюджет';

  @override
  String get glyphFood => 'Продукты';

  @override
  String get glyphBank => 'Банк';

  @override
  String get glyphTravel => 'Путешествия';

  @override
  String get glyphCar => 'Автомобиль';

  @override
  String get glyphBike => 'Велосипед';

  @override
  String get glyphCamp => 'Природа';

  @override
  String get glyphBeach => 'Отпуск';

  @override
  String get glyphTrain => 'Поезд';

  @override
  String get glyphSport => 'Спорт';

  @override
  String get glyphHealth => 'Здоровье';

  @override
  String get glyphStar => 'Избранное';

  @override
  String get glyphMusic => 'Музыка';

  @override
  String get glyphArt => 'Творчество';

  @override
  String get glyphGames => 'Игры';

  @override
  String get constellations => 'Северное сияние';

  @override
  String get checksLabel => 'Кипарисовая роща';

  @override
  String get customAccent => 'Свой цвет';

  @override
  String get hexError => 'Укажите шесть знаков, например #8E75FF';

  @override
  String get hueLabel => 'Оттенок';

  @override
  String get saturationLabel => 'Насыщенность';

  @override
  String get brightnessLabel => 'Яркость';

  @override
  String get patternsLabel => 'Пейзажи';

  @override
  String get gradientsLabel => 'Градиенты';

  @override
  String get imagesLabel => 'Изображения';

  @override
  String get galleryLabel => 'Выбрать фото';

  @override
  String get filesLabel => 'Из файлов';

  @override
  String get photoError =>
      'Выберите JPEG, PNG или WebP до 24 МБ и 48 мегапикселей.';

  @override
  String get missingPhoto => 'Изображение недоступно. Включён стандартный фон.';

  @override
  String get removePhoto => 'Убрать фон';

  @override
  String get zoomLabel => 'Масштаб';

  @override
  String get horizontalLabel => 'По горизонтали';

  @override
  String get verticalLabel => 'По вертикали';

  @override
  String get blurLabel => 'Размытие';

  @override
  String get shadeLabel => 'Затемнение';

  @override
  String get directionLabel => 'Направление';

  @override
  String get firstColour => 'Первый цвет';

  @override
  String get secondColour => 'Второй цвет';

  @override
  String get solidLabel => 'Один цвет';

  @override
  String get resetStyle => 'Сбросить оформление';

  @override
  String get forestLabel => 'Хвойный лес';

  @override
  String get cubesLabel => 'Дюны';

  @override
  String get wavesLabel => 'Маяк';

  @override
  String get dotsLabel => 'Цветущая долина';

  @override
  String get previewOne => 'Составить план на день';

  @override
  String get previewTwo => 'Работа над проектом';

  @override
  String get previewThree => 'Купить продукты';

  @override
  String get colourNote =>
      'Цвет элементов подстраивается для читаемости текста.';

  @override
  String get gradientViolet => 'Сумерки';

  @override
  String get gradientSea => 'Лагуна';

  @override
  String get gradientRose => 'Закат';

  @override
  String get gradientSky => 'Небо';

  @override
  String get gradientPine => 'Мох';

  @override
  String get gradientBerry => 'Ягоды';

  @override
  String get dayNames => 'Вс,Пн,Вт,Ср,Чт,Пт,Сб';

  @override
  String get reminder => 'Напоминание';

  @override
  String get repeatTask => 'Повтор';

  @override
  String get inHour => 'Через час';

  @override
  String get customTime => 'Выбрать дату и время';

  @override
  String get noReminder => 'Без напоминания';

  @override
  String get noRepeat => 'Не повторять';

  @override
  String get daily => 'Ежедневно';

  @override
  String get weekdays => 'По будням';

  @override
  String get weekly => 'Еженедельно';

  @override
  String get monthly => 'Ежемесячно';

  @override
  String get yearly => 'Ежегодно';

  @override
  String get chosenDays => 'Выбрать дни недели';

  @override
  String get everyDays => 'Каждые N дней';

  @override
  String get daysCount => 'Дни (1–365)';

  @override
  String get futureTime => 'Укажите время в будущем';

  @override
  String get enableAlerts =>
      'Разрешите уведомления SvoiDo в настройках Android.';

  @override
  String get alarmDelay =>
      'В режиме энергосбережения Android может задержать напоминание.';

  @override
  String get snooze => 'Отложить на 10 мин';

  @override
  String get interval => 'Интервал';

  @override
  String get daysUnit => 'дн.';

  @override
  String get alarmError =>
      'Не удалось обновить напоминания Android. Откройте SvoiDo заново.';

  @override
  String get suggestions => 'Предложения';

  @override
  String get addToday => 'Добавить в «Мой день»';

  @override
  String get noSuggestions => 'Нет других незавершённых задач';

  @override
  String get sortBy => 'Сортировка';

  @override
  String get newest => 'Сначала новые';

  @override
  String get byTitle => 'По названию';

  @override
  String get byDay => 'По дате «Моего дня»';

  @override
  String get manualOrder => 'Вручную';

  @override
  String get selectTasks => 'Выбрать задачи';

  @override
  String get selectedLabel => 'Выбрано';

  @override
  String get bulkDeleted => 'Задачи в корзине';

  @override
  String get applied => 'Задачи обновлены';

  @override
  String get appTitle => 'SvoiDo';

  @override
  String get tagline => 'Свои дела. Свои правила.';

  @override
  String get chooseStorage => 'Где хранить ваши задачи?';

  @override
  String get deviceTitle => 'На устройстве';

  @override
  String get deviceBody =>
      'Начните без регистрации. Задачи будут доступны без интернета.';

  @override
  String get cloudTitle => 'Яндекс Диск';

  @override
  String get refreshProfile => 'Обновить имя и фото';

  @override
  String get localName => 'Имя без Яндекс ID';

  @override
  String get exitHelp =>
      'При выходе задачи останутся на устройстве и на Диске. Синхронизация остановится. Имя и фото Яндекса будут удалены с устройства.';

  @override
  String get cloudBody =>
      'Войдите для загрузки имени и фото. Синхронизацию задач с Диском можно включить позже.';

  @override
  String get cloudMessage =>
      'В этой сборке вход через Яндекс ID отключён. Для входа нужна версия с настроенным Яндекс ID. Задачи доступны на устройстве.';

  @override
  String get useDevice => 'Продолжить на устройстве';

  @override
  String get back => 'Назад';

  @override
  String get cancel => 'Отмена';

  @override
  String get saveAppearance => 'Сохранить оформление';

  @override
  String get save => 'Сохранить';

  @override
  String get create => 'Создать';

  @override
  String get close => 'Закрыть';

  @override
  String get retry => 'Повторить';

  @override
  String get storageError => 'Не удалось открыть локальные данные.';

  @override
  String get taskConflict =>
      'Задача уже изменилась. Скопируйте свои правки и откройте её заново.';

  @override
  String get largeNote =>
      'Заметка слишком велика для синхронизации. Сократите её перед сохранением.';

  @override
  String get longName =>
      'Название превышает допустимую длину. Составные символы могут занимать несколько позиций.';

  @override
  String get saveBeforeDelete =>
      'Перед удалением сохраните изменения или выйдите из редактора без сохранения.';

  @override
  String get saveError => 'Не удалось сохранить изменения. Попробуйте ещё раз.';

  @override
  String get localProfile => 'Локальный профиль';

  @override
  String get syncOff => 'Без фоновой синхронизации';

  @override
  String get profile => 'Профиль';

  @override
  String get settings => 'Настройки';

  @override
  String get displayName => 'Имя профиля';

  @override
  String get search => 'Поиск';

  @override
  String get searchHint => 'Название, заметка или шаг';

  @override
  String get moveUp => 'Переместить выше';

  @override
  String get moveDown => 'Переместить ниже';

  @override
  String get keepDraft => 'Сохранить черновик';

  @override
  String get noResults => 'Ничего не найдено';

  @override
  String get inbox => 'Задачи';

  @override
  String get day => 'Мой день';

  @override
  String get important => 'Важно';

  @override
  String get planned => 'Запланировано';

  @override
  String get allTasks => 'Все задачи';

  @override
  String get done => 'Выполненные';

  @override
  String get trash => 'Удалённые';

  @override
  String get yourLists => 'Мои списки';

  @override
  String get noLists => 'Пока нет списков';

  @override
  String get newList => 'Создать список';

  @override
  String get newGroup => 'Создать группу';

  @override
  String get name => 'Название';

  @override
  String get listIcon => 'Значок';

  @override
  String get group => 'Группа';

  @override
  String get ungrouped => 'Без группы';

  @override
  String get emptyGroup => 'В группе пока нет списков';

  @override
  String get addTask => 'Добавить задачу';

  @override
  String get taskTitle => 'Название задачи';

  @override
  String get noTasks => 'Здесь пока нет задач';

  @override
  String get details => 'Детали задачи';

  @override
  String get note => 'Заметка';

  @override
  String get list => 'Список';

  @override
  String get due => 'Срок';

  @override
  String get today => 'Сегодня';

  @override
  String get tomorrow => 'Завтра';

  @override
  String get nextWeek => 'Через неделю';

  @override
  String get chooseDate => 'Выбрать дату';

  @override
  String get noDate => 'Без даты';

  @override
  String get finish => 'Выполнить';

  @override
  String get reopen => 'Вернуть в работу';

  @override
  String get markImportant => 'Отметить важной';

  @override
  String get unmarkImportant => 'Снять важность';

  @override
  String get remove => 'Удалить';

  @override
  String get restore => 'Восстановить';

  @override
  String get deleted => 'Задача удалена';

  @override
  String get listDeleted => 'Список удалён';

  @override
  String get stepDeleted => 'Шаг удалён';

  @override
  String get undoFailed =>
      'Не удалось отменить. Проверьте текущее состояние записи.';

  @override
  String get undo => 'Отменить';

  @override
  String get notFound => 'Задача или список недоступны';

  @override
  String get createdOn => 'Создано';

  @override
  String get keepEditing => 'Продолжить ввод';

  @override
  String get discard => 'Сбросить';

  @override
  String get discardDraft => 'Сбросить черновик?';

  @override
  String get appearance => 'Оформление';

  @override
  String get language => 'Язык';

  @override
  String get system => 'Как в системе';

  @override
  String get light => 'Светлая';

  @override
  String get dark => 'Тёмная';

  @override
  String get amoled => 'AMOLED';

  @override
  String get russian => 'Русский';

  @override
  String get english => 'Английский';

  @override
  String get signInYandex => 'Войти с Яндекс ID';

  @override
  String get connectYandex => 'Подключить Яндекс ID';

  @override
  String get about => 'О SvoiDo';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get privacyDate => 'Редакция от 18 декабря 2026 г.';

  @override
  String get privacyHeading0 => 'На устройстве';

  @override
  String get privacyBody0 =>
      'Задачи, шаги, заметки, напоминания, настройки, выбранные фоны и вложения хранятся на устройстве. Приложение можно использовать без регистрации. Android может показывать названия задач в уведомлениях и виджете. Ограничить их видимость можно в настройках Android или убрав виджет.';

  @override
  String get privacyHeading1 => 'Вход через Яндекс ID';

  @override
  String get privacyBody1 =>
      'При входе Яндекс обрабатывает запрос авторизации. SvoiDo получает идентификатор аккаунта, имя, данные аватара и токен доступа. Сведения о сессии зашифрованы с помощью ключа из Android Keystore. Копия аватара нужна для показа без сети. При выходе с устройства локальная сессия и кэш профиля удаляются. Доступ приложения можно отозвать в Яндекс ID.';

  @override
  String get privacyHeading2 => 'Синхронизация';

  @override
  String get privacyBody2 =>
      'Если вы включите обмен, SvoiDo передаст в папку приложения на вашем Яндекс Диске журнал изменений списков, задач и шагов. Он включает заметки, сроки, напоминания, сведения об удалении, идентификатор устройства в приложении и номера операций. При автосинхронизации обмен возможен в фоне. Сквозного шифрования нет. Для сервисов Яндекса действует политика Яндекса.';

  @override
  String get privacyHeading3 => 'Хранение и удаление';

  @override
  String get privacyBody3 =>
      'Удаление задачи не стирает её историю из журнала. Выход останавливает обмен, но сохраняет задачи и привязку данных к аккаунту. Для полного удаления остановите обмен на всех устройствах, очистите данные SvoiDo в Android и отдельно удалите папку приложения и её содержимое из корзины Яндекс Диска. Удалите также созданные вами копии и экспорты. Обычные файлы JSON и CSV не зашифрованы. Для копии с паролем приложение шифрует файл на устройстве. Пароль не сохраняется. Импортированные записи хранятся вместе с остальными задачами.';

  @override
  String get privacyHeading4 => 'Сайт и обновления';

  @override
  String get privacyBody4 =>
      'При открытии сайта, проверке версий и скачивании APK инфраструктура GitHub получает IP-адрес, время запроса, адрес файла и технические заголовки браузера или приложения. Это нужно для доставки файлов и защиты сервиса. В версии с сайта проверка возможна автоматически при запуске, загрузка — в безлимитной сети. Содержимое задач для этого не передаётся. Сроки хранения сетевых журналов определяет поставщик. В версии из RuStore обновлениями управляет магазин. При ручной проверке открывается карточка приложения в RuStore. Текст задач для распознавания дат не передаётся по сети.';

  @override
  String get privacyHeading5 => 'Автор и обращения';

  @override
  String get privacyBody5 =>
      'Автор SvoiDo — MagisterGudvin. В приложении и на сайте нет рекламных трекеров и сторонней аналитики поведения. По вопросам конфиденциальности используйте профиль автора на GitHub @MagisterGudvin. Не публикуйте личные данные, токены, резервные копии и содержимое задач в открытых обращениях.';

  @override
  String get chooseIcon => 'Выберите значок';

  @override
  String get saveTask => 'Сохранить задачу';

  @override
  String get saveName => 'Сохранить имя';

  @override
  String get groupMenu => 'Выбрать группу';

  @override
  String get chooseList => 'Выбрать список';

  @override
  String get more => 'Ещё';

  @override
  String get openTask => 'Открыть задачу';

  @override
  String get edit => 'Изменить';

  @override
  String get getStarted => 'Начать';

  @override
  String get chooseProfile => 'Выберите профиль';

  @override
  String get cloudProfile => 'Облачный профиль';

  @override
  String get worksOffline => 'Работает офлайн';

  @override
  String get noAccountNeeded => 'Без регистрации';

  @override
  String get storedOnDevice => 'Ваши задачи хранятся на этом устройстве.';

  @override
  String get cloudDetails => 'О синхронизации';

  @override
  String get manageLists => 'Управлять списками';

  @override
  String get finishManagingLists => 'Завершить редактирование списков';

  @override
  String get accent => 'Цветовой акцент';

  @override
  String get background => 'Фон';

  @override
  String get cardOpacity => 'Непрозрачность карточек';

  @override
  String get inheritAppearance => 'Использовать оформление приложения';

  @override
  String get listAppearance => 'Оформление списка';

  @override
  String get theme => 'Тема';

  @override
  String get lavender => 'Лаванда';

  @override
  String get blue => 'Голубой';

  @override
  String get mint => 'Мятный';

  @override
  String get amber => 'Янтарный';

  @override
  String get coral => 'Коралловый';

  @override
  String get orchid => 'Орхидея';

  @override
  String get leaves => 'Летний луг';

  @override
  String get stars => 'Лунное озеро';

  @override
  String get contours => 'Морской закат';

  @override
  String get mountains => 'Снежные вершины';

  @override
  String get orbits => 'Сатурн';

  @override
  String get plain => 'Однотонный';

  @override
  String dayHeadingDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMMEEEEd(
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get addStep => 'Добавить шаг';

  @override
  String get editStep => 'Изменить шаг';

  @override
  String get deleteList => 'Удалить список';

  @override
  String get restoreList => 'Восстановить список';

  @override
  String get moveListToTrash => 'Переместить список и его задачи в корзину?';

  @override
  String get listTemplates => 'Шаблоны списков';

  @override
  String get templateTasks => 'По одной задаче на строку';

  @override
  String get longTask => 'До 500 символов в каждой задаче';

  @override
  String get homeTemplate => 'Дом и семья';

  @override
  String get homeTasks =>
      'Составить меню на неделю\nПроверить запасы дома\nСобрать список покупок';

  @override
  String get parentsTemplate => 'Родители';

  @override
  String get parentsTasks =>
      'Сверить расписание ребёнка\nПодготовить вещи на завтра\nЗапланировать семейный выходной';

  @override
  String get fitnessTemplate => 'Тренировки и питание';

  @override
  String get fitnessTasks =>
      'Выбрать дни для тренировок\nПодготовить спортивную форму\nСоставить меню на день';

  @override
  String get projectTemplate => 'Личные проекты';

  @override
  String get projectTasks =>
      'Описать желаемый результат\nВыбрать первый небольшой шаг\nНазначить время для проверки результата';

  @override
  String get booksTemplate => 'Книги и обучение';

  @override
  String get booksTasks =>
      'Выбрать книгу или курс\nПрочитать первую главу\nЗаписать одну идею для практики';

  @override
  String get billsTemplate => 'Бытовые платежи';

  @override
  String get billsTasks =>
      'Передать показания счётчиков\nОплатить коммунальные услуги\nПроверить оплату интернета';
}
