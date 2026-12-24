// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class StringsEn extends Strings {
  StringsEn([String locale = 'en']) : super(locale);

  @override
  String get selectTaskHint => 'Select a task from the list';

  @override
  String get taskCompleted => 'Task completed';

  @override
  String get tasksCompleted => 'Tasks completed';

  @override
  String get recoveryHint =>
      'Recover tasks from a copy saved before syncing with Disk.';

  @override
  String get appearanceHint =>
      'Choose the theme, background, colors and list tabs.';

  @override
  String get languageHint => 'Choose the language for menus and actions.';

  @override
  String get transferHint => 'Import tasks from a file or save a copy.';

  @override
  String get smartHint =>
      'Suggest dates and times from titles such as “tomorrow at 9:00”.';

  @override
  String get keepListHint => 'Keep the same list for the next task.';

  @override
  String get reviewHintSettings =>
      'In My Day, show the morning plan from 5 am to noon and the daily summary from 6 pm to midnight.';

  @override
  String get reviewChanged =>
      'The day or tasks have changed. Check the list before moving tasks.';

  @override
  String get partTimesHint =>
      'Set the times used for morning, afternoon, evening and night.';

  @override
  String get dataHint => 'View task statistics and storage usage.';

  @override
  String get widgetListHint =>
      'Choose where to save tasks added from the widget.';

  @override
  String get privacyHint =>
      'Learn where data is stored and what is shared during sync.';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get allTab => 'All';

  @override
  String get tabsTitle => 'Tabs and lists';

  @override
  String get tabsOrder => 'Change order';

  @override
  String get tabsPin => 'Pin';

  @override
  String get tabsUnpin => 'Unpin';

  @override
  String get tabRename => 'Rename';

  @override
  String get tabIcon => 'Icon and color';

  @override
  String get tabCounts => 'Task counts';

  @override
  String get tabIcons => 'Tab icons';

  @override
  String get tabStart => 'Start tab';

  @override
  String get tabRecent => 'Last opened';

  @override
  String get tabShow => 'Show tab';

  @override
  String get tabHide => 'Hide tab';

  @override
  String get findList => 'Search lists';

  @override
  String get listsMenu => 'List management';

  @override
  String get autoCopies => 'Automatic backups';

  @override
  String get autoExplain =>
      'Once a day Android saves unencrypted JSON in the local folder you choose. This includes tasks, lists, steps and attachments, including trash. Limit — 16 MB. Only older, unchanged automatic backups in this folder are removed after the new copy is verified. Manual backups are kept.';

  @override
  String get autoKeep => 'Backups to keep';

  @override
  String get autoSelect => 'Choose folder and enable';

  @override
  String get autoDisable => 'Disable and keep files';

  @override
  String get autoFailed =>
      'Backup could not finish. Check folder access, free space and backup size.';

  @override
  String get autoPending => 'First backup scheduled';

  @override
  String get autoOff => 'Automatic backups are off';

  @override
  String get taskTimer => 'Task timer';

  @override
  String get startExecution => 'Start task';

  @override
  String timerLocal(Object n) {
    return 'On this device · $n min';
  }

  @override
  String get taskDuration => 'Time estimate';

  @override
  String get localEstimate => 'Only on this device. Leave blank to clear.';

  @override
  String durationSum(Object h, Object m) {
    return 'About $h h $m min';
  }

  @override
  String timeCoverage(Object count, Object total) {
    return 'Estimated — $count of $total';
  }

  @override
  String get noEstimate => 'No estimates yet';

  @override
  String get completedHere => 'Completed on this device';

  @override
  String get historyScope =>
      'Since 0.17. Counts the last local completion of each completed task outside the trash.';

  @override
  String get thisWeekStats => 'This week';

  @override
  String get thisMonthStats => 'This month';

  @override
  String get weekTrend => 'Last 7 days';

  @override
  String get syncDate => 'Last successful sync';

  @override
  String get clearOldViews => 'Clear viewer copies older than 24 hours';

  @override
  String get viewsCleared => 'Old viewer copies cleared';

  @override
  String get viewsFailed => 'Could not clear all viewer copies';

  @override
  String get backupDate => 'Last backup saved from this device';

  @override
  String get taskStats => 'Statistics';

  @override
  String get openByList => 'Open tasks by list';

  @override
  String get lateCount => 'Overdue';

  @override
  String get diskPaired => 'Workspace linked to Disk';

  @override
  String get diskLocal => 'Local workspace';

  @override
  String get partTimes => 'Suggested times';

  @override
  String get partMorning => 'Morning';

  @override
  String get partAfternoon => 'Afternoon';

  @override
  String get partEvening => 'Evening';

  @override
  String get partNight => 'Night';

  @override
  String get sessionSaved => 'Tasks created';

  @override
  String get csvExternal => 'CSV from another app';

  @override
  String get csvHint =>
      'Up to 5,000 UTF-8 rows with headers. Use commas, semicolons or tabs. Lists in the file are imported into separate lists.';

  @override
  String get csvIgnore => 'Skip';

  @override
  String get csvInvalid =>
      'Check the CSV columns. Use YYYY-MM-DD or DD.MM.YYYY dates, HH:MM times and yes or no flags.';

  @override
  String get oneTask => 'One task';

  @override
  String get focusStart => 'Start';

  @override
  String get focusPause => 'Pause';

  @override
  String get focusContinue => 'Resume';

  @override
  String get focusStop => 'Stop timer';

  @override
  String get focusNext => 'Next task';

  @override
  String get focusLater => 'Plan for tomorrow';

  @override
  String get stopwatch => 'Stopwatch';

  @override
  String get focusBreak => 'Break';

  @override
  String get focusMinutes => 'Minutes (1–1440)';

  @override
  String get focusOther => 'Another session is active';

  @override
  String get focusEnd => 'Time is up';

  @override
  String get reviewDay => 'Morning and evening reviews';

  @override
  String get planMorning => 'Plan the day';

  @override
  String get moveTomorrow => 'Move to tomorrow’s plan';

  @override
  String get dayProgress => 'Completed';

  @override
  String get reviewHint => 'Due dates and reminders will stay the same.';

  @override
  String get beforeLunch => 'Before noon';

  @override
  String get quickWidget => 'New task widget';

  @override
  String get quickWidgetHelp =>
      'Add the New task widget to your Android home screen, then choose its list here.';

  @override
  String get protectedBackup => 'Password-protected backup';

  @override
  String get backupPassword => 'Password';

  @override
  String get confirmBackupPassword => 'Repeat password';

  @override
  String get backupWarning =>
      'Use 12 to 512 characters. If you lose your password, you cannot recover the backup. Requires Android 8 or later.';

  @override
  String get unlockBackup => 'Open backup';

  @override
  String get badPassword =>
      'Cannot open backup. Check your password, file version and integrity.';

  @override
  String get backupUnsupported =>
      'Protected backups require Android 8 or later.';

  @override
  String get backupSafety =>
      'We recommend backing up your current data before import.';

  @override
  String get importText => 'Text and Markdown';

  @override
  String get readClipboard => 'From clipboard';

  @override
  String get textLimit =>
      'Up to 500 lines of 500 characters each, UTF-8. Select the lines to add.';

  @override
  String get badText =>
      'Check encoding and list length. Use non-empty UTF-8 text up to 500 lines and 1 MB.';

  @override
  String get saveBatch => 'Create tasks';

  @override
  String get dataLists => 'Lists';

  @override
  String get dataSteps => 'Steps';

  @override
  String get dataDb => 'SQLite database';

  @override
  String get dataPhotos => 'Background photos';

  @override
  String get dataCache => 'Temporary files';

  @override
  String get reasonLate => 'Overdue';

  @override
  String get reasonDue => 'Due today';

  @override
  String get reasonYesterday => 'On yesterday’s plan';

  @override
  String get reasonRepeat => 'Repeating';

  @override
  String get reasonOpen => 'No deadline';

  @override
  String get myDataTitle => 'My data';

  @override
  String get dataTasks => 'Active tasks';

  @override
  String get dataDone => 'Completed';

  @override
  String get dataFiles => 'Attachments';

  @override
  String get dataNotes => 'Notes';

  @override
  String get dataDeleted => 'Trash';

  @override
  String get smartInput => 'Smart suggestions';

  @override
  String get keepList => 'Keep list for consecutive tasks';

  @override
  String get pasteList => 'Paste a list';

  @override
  String get separateTasks => 'Separate tasks';

  @override
  String get singleNote => 'One task with a note';

  @override
  String get withSteps => 'Task with steps';

  @override
  String get repeatedLine => 'Repeated line';

  @override
  String get checkAppUpdate => 'Check for updates';

  @override
  String get updatePolicy => 'Automatic downloads on unmetered networks.';

  @override
  String get verifyingUpdate => 'Verifying update…';

  @override
  String get appCurrent => 'No updates available';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get updateReady => 'Update ready';

  @override
  String get updateLater => 'Later';

  @override
  String updateSize(int mb) {
    return '$mb MB';
  }

  @override
  String get downloadUpdate => 'Download';

  @override
  String get downloadingUpdate => 'Downloading SvoiDo update…';

  @override
  String get installUpdate => 'Install';

  @override
  String get installNotice =>
      'Save any pending edits. Android will ask you to confirm installation.';

  @override
  String get allowInstaller =>
      'Allow installs from SvoiDo in Android settings, then tap Install again.';

  @override
  String get updateRejected =>
      'APK verification failed. Installation cancelled.';

  @override
  String get updateFailed =>
      'Could not update the app. Check your connection and storage and try again.';

  @override
  String get navLists => 'Lists';

  @override
  String get navPlan => 'Plan';

  @override
  String get editTask => 'Edit task';

  @override
  String get reminderTime => 'Time';

  @override
  String undoClock(int seconds) {
    return 'Undo for ${seconds}s';
  }

  @override
  String listTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String get msTitle => 'Import from Microsoft To Do';

  @override
  String get msHelp =>
      'Choose JSON from export-todo.ps1. You can select lists before importing.';

  @override
  String get msChoose => 'Choose lists';

  @override
  String get msAll => 'All lists';

  @override
  String get msReview => 'Review';

  @override
  String msCount(Object count) {
    return 'Tasks in list — $count';
  }

  @override
  String get msFields =>
      'Titles, notes, due dates, importance, completion and steps are included. HTML stays as plain text. Attachments, recurrence, reminders and My Day are excluded.';

  @override
  String get msNotice =>
      'Existing entries will stay unchanged. New tasks will join the SvoiDo sync queue. Microsoft To Do will stay unchanged.';

  @override
  String get msInvalid =>
      'Cannot verify the Microsoft To Do export. Choose a complete JSON file from export-todo.ps1. List names must be at most 160 characters, task and step titles at most 500.';

  @override
  String get importFailed =>
      'Could not save the import. Changes were rolled back.';

  @override
  String get sharePreview => 'Create a task from text';

  @override
  String get sharedSaved => 'Task created';

  @override
  String get shareInvalid =>
      'Choose text or a link up to 32,000 characters without attachments.';

  @override
  String get widgetSetup => 'Open SvoiDo and choose a profile';

  @override
  String get bytesUnit => 'B';

  @override
  String get kiloUnit => 'KB';

  @override
  String get megaUnit => 'MB';

  @override
  String get attachmentHeader => 'Attachments';

  @override
  String get addFile => 'Attach a file';

  @override
  String get attachmentLocal =>
      'Up to 5 MB per file. Attachments are saved immediately on this device and included in JSON backups. They are not synced to Yandex Disk.';

  @override
  String get fileOpen => 'Open file';

  @override
  String get fileSave => 'Save a copy';

  @override
  String get fileDelete => 'Delete attachment?';

  @override
  String get fileDeleteHint => 'The original file will be kept.';

  @override
  String get fileError =>
      'Could not read or save the file. Check its format and available space.';

  @override
  String get fileExists => 'This file is already attached.';

  @override
  String get fileBig => 'Choose an attachment up to 5 MB.';

  @override
  String get fileViewer => 'No app can open this file. You can save a copy.';

  @override
  String get fileSaved => 'File saved';

  @override
  String get dataTransfer => 'Import and export';

  @override
  String get fileBackup => 'JSON backup';

  @override
  String get backupHelp =>
      'Groups, lists, tasks, steps and attachments, including trash. No profile, settings or tokens.';

  @override
  String get fileCsv => 'Export CSV';

  @override
  String get csvHelp =>
      'Editable table without attachments. Keep headers and IDs to import it back.';

  @override
  String get fileImport => 'Import from file';

  @override
  String get importHelp =>
      'SvoiDo JSON or CSV. Review the contents before importing.';

  @override
  String get filePrivacy =>
      'Standard JSON and CSV files are not encrypted. Save them in a secure place. Maximum file size is 16 MB.';

  @override
  String get importPreview => 'Review import';

  @override
  String importSummary(
    Object files,
    Object groups,
    Object lists,
    Object skipped,
    Object steps,
    Object tasks,
  ) {
    return 'Groups — $groups\nLists — $lists\nTasks — $tasks\nSteps — $steps\nAttachments — $files\nDuplicates skipped — $skipped';
  }

  @override
  String get importNotice =>
      'Existing records are kept. Imported reminders and repeats will be active. New tasks join the sync queue.';

  @override
  String get importNow => 'Add records';

  @override
  String importComplete(Object count) {
    return 'Records added — $count';
  }

  @override
  String get importInvalid =>
      'Could not verify the SvoiDo file. Data was not changed.';

  @override
  String get importLimit =>
      'Limit of 16 MB and 50,000 records. Choose CSV to transfer without attachments.';

  @override
  String get importAgain => 'Data has changed. Select the file again.';

  @override
  String get automaticSync => 'Automatic sync';

  @override
  String get autoHelp => 'About every 15 minutes. Android may delay a run.';

  @override
  String get autoFirst => 'Confirm the first manual sync to enable this.';

  @override
  String get wifiOnly => 'Wi-Fi only';

  @override
  String get wifiHelp => 'For both manual and automatic task sync';

  @override
  String get wifiWait => 'Connect to Wi-Fi with internet access to sync.';

  @override
  String get syncRunning => 'Sync is already running. Try again later.';

  @override
  String get autoOk => 'Last background sync completed';

  @override
  String get autoFail =>
      'Background sync failed. Check your connection and account.';

  @override
  String get localData => 'On-device storage';

  @override
  String get diskSettings => 'Account and sync';

  @override
  String get recoveryTitle => 'Pre-sync backup';

  @override
  String get recoverGroup => 'Recovered from backup';

  @override
  String get recoveryEmpty =>
      'A backup is created at the first merge with Disk. There is nothing to recover yet.';

  @override
  String get recoveryDone =>
      'Copies were added to the Recovered from backup group.';

  @override
  String get recoveryError => 'Recovery failed. Current data is unchanged.';

  @override
  String get recoveryHelp =>
      'Creates a separate group and keeps current tasks. Trash, reminders, repeat rules and My Day flags are excluded. New copies join the sync queue.';

  @override
  String recoveryCount(Object steps, Object tasks) {
    return 'Tasks — $tasks, steps — $steps.';
  }

  @override
  String get recoverCopies => 'Add copies';

  @override
  String syncPending(Object count) {
    return 'Queued records — $count';
  }

  @override
  String get syncFull => 'Disk is full. Changes remain queued.';

  @override
  String get syncRate => 'Disk has limited requests. Try syncing later.';

  @override
  String get syncInvalid =>
      'The journal is incomplete, damaged or too large. Sync stopped.';

  @override
  String get syncWrong =>
      'These tasks belong to another Yandex ID. Sign in with the original account.';

  @override
  String syncResult(Object received, Object sent) {
    return 'Journal records sent — $sent, received — $received.';
  }

  @override
  String syncConfirm(Object lists, Object tasks) {
    return 'Tasks on this device — $tasks. Lists — $lists. Includes trash. Change history, including notes and deleted entries, will be stored on Yandex Disk without end-to-end encryption. This workspace will be linked to the selected account even after sign-out.';
  }

  @override
  String get syncTitle => 'Merge tasks?';

  @override
  String get mergeAction => 'Sync now';

  @override
  String get syncNowShort => 'Sync now';

  @override
  String get autoSyncShort => 'Auto sync';

  @override
  String get syncNow => 'Sync now';

  @override
  String get authTimeout => 'Request timed out. Try again or continue offline.';

  @override
  String get accountIntro =>
      'Connect Yandex ID. Start the first sync manually.';

  @override
  String get accountConnected => 'Yandex ID connected';

  @override
  String get accountLocal =>
      'The access check only reads folder metadata. Sync merges lists, tasks and steps across your devices.';

  @override
  String get diskListingFailed => 'Could not list files on Disk.';

  @override
  String get diskDownloadFailed => 'Could not download changes.';

  @override
  String get diskUploadFailed => 'Could not upload changes.';

  @override
  String get diskFolderMissing =>
      'App folder not found. Check Disk access and the app folder permission in Yandex ID.';

  @override
  String get diskFileMissing =>
      'A sync file or folder is missing. Check the app folder on Disk before retrying.';

  @override
  String get diskLocked => 'Disk is temporarily read-only. Try syncing later.';

  @override
  String get diskRequest => 'Disk rejected the request.';

  @override
  String get diskResponse => 'Could not read the Disk response. Sync stopped.';

  @override
  String get diskConflict =>
      'Disk reported a conflict. Check the app folder and retry.';

  @override
  String get diskUnavailable =>
      'Disk is temporarily unavailable. Please retry later.';

  @override
  String get diskCheck => 'Check Disk access';

  @override
  String get diskOk => 'App folder accessible';

  @override
  String get accountExit => 'Sign out on this device';

  @override
  String get accountExpired => 'Access expired or was revoked. Sign in again.';

  @override
  String get accountNetwork => 'Could not reach Yandex. Check your connection.';

  @override
  String get accountDenied =>
      'Access denied. Check app permissions in Yandex ID.';

  @override
  String get accountError => 'Request failed. Please try again.';

  @override
  String get accountStorage =>
      'Secure storage is unavailable. Try signing out and signing in again.';

  @override
  String get accountRetry => 'Retry check';

  @override
  String get accountCancelled => 'Sign-in cancelled';

  @override
  String get separateStyles => 'Separate styles';

  @override
  String get separateHelp =>
      'Choose colours, background and opacity for each theme. Turning this off applies the selected style to both themes.';

  @override
  String get lightStyle => 'Light style';

  @override
  String get darkStyle => 'Dark style';

  @override
  String get iconSet => 'Icons';

  @override
  String get emojiSet => 'Emoji';

  @override
  String get iconSearch => 'Search icons and emoji';

  @override
  String get iconDefault => 'Default icon';

  @override
  String get iconAll => 'All';

  @override
  String get iconTint => 'Icon colour';

  @override
  String get iconHomeGroup => 'Home';

  @override
  String get iconWorkGroup => 'Work & study';

  @override
  String get iconShopGroup => 'Shopping';

  @override
  String get iconTripGroup => 'Travel';

  @override
  String get iconLifeGroup => 'Interests';

  @override
  String get iconUseEmoji => 'Use this emoji';

  @override
  String get fontSizeLabel => 'Text size';

  @override
  String get rowDensity => 'List spacing';

  @override
  String get tightRows => 'Compact';

  @override
  String get normalRows => 'Standard';

  @override
  String get roomyRows => 'Spacious';

  @override
  String get textHelp => 'Adjusts text relative to the system size.';

  @override
  String get glyphHome => 'Home';

  @override
  String get glyphKitchen => 'Kitchen';

  @override
  String get glyphPet => 'Pets';

  @override
  String get glyphPlants => 'Plants';

  @override
  String get glyphFamily => 'Family';

  @override
  String get glyphClean => 'Cleaning';

  @override
  String get glyphWork => 'Work';

  @override
  String get glyphRocket => 'Projects';

  @override
  String get glyphSchool => 'School';

  @override
  String get glyphBooks => 'Books';

  @override
  String get glyphCode => 'Code';

  @override
  String get glyphIdea => 'Ideas';

  @override
  String get glyphCart => 'Shopping';

  @override
  String get glyphBill => 'Bills';

  @override
  String get glyphGift => 'Gifts';

  @override
  String get glyphWallet => 'Budget';

  @override
  String get glyphFood => 'Groceries';

  @override
  String get glyphBank => 'Bank';

  @override
  String get glyphTravel => 'Travel';

  @override
  String get glyphCar => 'Car';

  @override
  String get glyphBike => 'Cycling';

  @override
  String get glyphCamp => 'Outdoors';

  @override
  String get glyphBeach => 'Holiday';

  @override
  String get glyphTrain => 'Train';

  @override
  String get glyphSport => 'Sport';

  @override
  String get glyphHealth => 'Health';

  @override
  String get glyphStar => 'Favourites';

  @override
  String get glyphMusic => 'Music';

  @override
  String get glyphArt => 'Art';

  @override
  String get glyphGames => 'Games';

  @override
  String get constellations => 'Northern lights';

  @override
  String get checksLabel => 'Cypress grove';

  @override
  String get customAccent => 'Custom colour';

  @override
  String get hexError => 'Enter six digits, e.g. #8E75FF';

  @override
  String get hueLabel => 'Hue';

  @override
  String get saturationLabel => 'Saturation';

  @override
  String get brightnessLabel => 'Brightness';

  @override
  String get patternsLabel => 'Landscapes';

  @override
  String get gradientsLabel => 'Gradients';

  @override
  String get imagesLabel => 'Images';

  @override
  String get galleryLabel => 'Choose a photo';

  @override
  String get filesLabel => 'From files';

  @override
  String get photoError =>
      'Choose a JPEG, PNG or WebP up to 24 MB and 48 megapixels.';

  @override
  String get missingPhoto => 'Image unavailable. Using the default background.';

  @override
  String get removePhoto => 'Remove background';

  @override
  String get zoomLabel => 'Zoom';

  @override
  String get horizontalLabel => 'Horizontal position';

  @override
  String get verticalLabel => 'Vertical position';

  @override
  String get blurLabel => 'Blur';

  @override
  String get shadeLabel => 'Dim';

  @override
  String get directionLabel => 'Direction';

  @override
  String get firstColour => 'First colour';

  @override
  String get secondColour => 'Second colour';

  @override
  String get solidLabel => 'Solid colour';

  @override
  String get resetStyle => 'Reset appearance';

  @override
  String get forestLabel => 'Pine forest';

  @override
  String get cubesLabel => 'Dunes';

  @override
  String get wavesLabel => 'Lighthouse';

  @override
  String get dotsLabel => 'Valley in bloom';

  @override
  String get previewOne => 'Plan the day';

  @override
  String get previewTwo => 'Work on project';

  @override
  String get previewThree => 'Buy groceries';

  @override
  String get colourNote => 'Controls adapt to keep text readable.';

  @override
  String get gradientViolet => 'Twilight';

  @override
  String get gradientSea => 'Lagoon';

  @override
  String get gradientRose => 'Sunset';

  @override
  String get gradientSky => 'Sky';

  @override
  String get gradientPine => 'Moss';

  @override
  String get gradientBerry => 'Berry';

  @override
  String get dayNames => 'Sun,Mon,Tue,Wed,Thu,Fri,Sat';

  @override
  String get reminder => 'Reminder';

  @override
  String get repeatTask => 'Repeat';

  @override
  String get inHour => 'In an hour';

  @override
  String get customTime => 'Pick date and time';

  @override
  String get noReminder => 'No reminder';

  @override
  String get noRepeat => 'Does not repeat';

  @override
  String get daily => 'Daily';

  @override
  String get weekdays => 'Weekdays';

  @override
  String get weekly => 'Weekly';

  @override
  String get monthly => 'Monthly';

  @override
  String get yearly => 'Yearly';

  @override
  String get chosenDays => 'Choose weekdays';

  @override
  String get everyDays => 'Every N days';

  @override
  String get daysCount => 'Days (1–365)';

  @override
  String get futureTime => 'Choose a future time';

  @override
  String get enableAlerts =>
      'Enable notifications for SvoiDo in Android settings.';

  @override
  String get alarmDelay => 'Android may delay reminders to save battery.';

  @override
  String get snooze => 'Snooze 10 min';

  @override
  String get interval => 'Interval';

  @override
  String get daysUnit => 'days';

  @override
  String get alarmError =>
      'Could not update Android reminders. Reopen SvoiDo to retry.';

  @override
  String get suggestions => 'Suggestions';

  @override
  String get addToday => 'Add to My Day';

  @override
  String get noSuggestions => 'No other open tasks';

  @override
  String get sortBy => 'Sort by';

  @override
  String get newest => 'Newest first';

  @override
  String get byTitle => 'Title';

  @override
  String get byDay => 'My Day date';

  @override
  String get manualOrder => 'Manual order';

  @override
  String get selectTasks => 'Select tasks';

  @override
  String get selectedLabel => 'Selected';

  @override
  String get bulkDeleted => 'Tasks deleted';

  @override
  String get applied => 'Tasks updated';

  @override
  String get appTitle => 'SvoiDo';

  @override
  String get tagline => 'Your tasks. Your rules.';

  @override
  String get chooseStorage => 'Where would you like to keep your tasks?';

  @override
  String get deviceTitle => 'On this device';

  @override
  String get deviceBody =>
      'Start without an account. Your tasks stay available offline.';

  @override
  String get cloudTitle => 'Yandex Disk';

  @override
  String get refreshProfile => 'Refresh name and photo';

  @override
  String get localName => 'Local profile name';

  @override
  String get exitHelp =>
      'Signing out stops sync and removes the Yandex name and photo from this device. Tasks stay on the device and on Disk.';

  @override
  String get cloudBody =>
      'Sign in to load your name and photo. You can enable task sync with Disk later.';

  @override
  String get cloudMessage =>
      'Yandex sign-in is disabled in this build. Install a build configured with a registered Yandex ID app to sign in. Tasks remain available offline.';

  @override
  String get useDevice => 'Continue on this device';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get saveAppearance => 'Save appearance';

  @override
  String get save => 'Save';

  @override
  String get create => 'Create';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Retry';

  @override
  String get storageError => 'Could not open your local data.';

  @override
  String get taskConflict =>
      'This task has changed. Copy your edits and reopen it.';

  @override
  String get largeNote =>
      'This note is too large to sync. Shorten it before saving.';

  @override
  String get longName =>
      'Name too long. Combined characters can take several positions.';

  @override
  String get saveBeforeDelete =>
      'Save your changes or leave the editor without saving before deleting.';

  @override
  String get saveError => 'Could not save your changes. Try again.';

  @override
  String get localProfile => 'Local profile';

  @override
  String get syncOff => 'Auto-sync is off';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get displayName => 'Display name';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Title, note or step';

  @override
  String get moveUp => 'Move up';

  @override
  String get moveDown => 'Move down';

  @override
  String get keepDraft => 'Save draft';

  @override
  String get noResults => 'No matching tasks';

  @override
  String get inbox => 'Tasks';

  @override
  String get day => 'My Day';

  @override
  String get important => 'Important';

  @override
  String get planned => 'Planned';

  @override
  String get allTasks => 'All tasks';

  @override
  String get done => 'Completed';

  @override
  String get trash => 'Recently deleted';

  @override
  String get yourLists => 'My lists';

  @override
  String get noLists => 'No lists yet';

  @override
  String get newList => 'New list';

  @override
  String get newGroup => 'New group';

  @override
  String get name => 'Name';

  @override
  String get listIcon => 'Icon';

  @override
  String get group => 'Group';

  @override
  String get ungrouped => 'No group';

  @override
  String get emptyGroup => 'No lists in this group';

  @override
  String get addTask => 'Add a task';

  @override
  String get taskTitle => 'Task title';

  @override
  String get noTasks => 'No tasks here yet';

  @override
  String get details => 'Task details';

  @override
  String get note => 'Note';

  @override
  String get list => 'List';

  @override
  String get due => 'Due date';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get nextWeek => 'In a week';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get noDate => 'No date';

  @override
  String get finish => 'Complete';

  @override
  String get reopen => 'Reopen';

  @override
  String get markImportant => 'Mark important';

  @override
  String get unmarkImportant => 'Remove importance';

  @override
  String get remove => 'Delete';

  @override
  String get restore => 'Restore';

  @override
  String get deleted => 'Task deleted';

  @override
  String get listDeleted => 'List deleted';

  @override
  String get stepDeleted => 'Step deleted';

  @override
  String get undoFailed =>
      'Could not undo. Check the current state of the item.';

  @override
  String get undo => 'Undo';

  @override
  String get notFound => 'Task or list unavailable';

  @override
  String get createdOn => 'Created';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discard => 'Discard';

  @override
  String get discardDraft => 'Discard this draft?';

  @override
  String get appearance => 'Appearance';

  @override
  String get language => 'Language';

  @override
  String get system => 'System default';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get amoled => 'AMOLED';

  @override
  String get russian => 'Russian';

  @override
  String get english => 'English';

  @override
  String get signInYandex => 'Sign in with Yandex ID';

  @override
  String get connectYandex => 'Connect Yandex ID';

  @override
  String get about => 'About SvoiDo';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyDate => 'Updated December 18, 2026';

  @override
  String get privacyHeading0 => 'On your device';

  @override
  String get privacyBody0 =>
      'Tasks, steps, notes, reminders, settings, chosen backgrounds and attachments are stored on your device. No account is required. Android can show task titles in notifications and the widget. Limit visibility in Android settings or remove the widget.';

  @override
  String get privacyHeading1 => 'Yandex ID';

  @override
  String get privacyBody1 =>
      'When you sign in, Yandex processes the authorization request. SvoiDo receives your account ID, name, avatar information and access token. Session details are encrypted with a key in Android Keystore. A cached avatar is available offline. Signing out removes the local session and profile cache. You can revoke access in Yandex ID.';

  @override
  String get privacyHeading2 => 'Sync';

  @override
  String get privacyBody2 =>
      'If you enable sync, SvoiDo sends a history of changes to lists, tasks and steps to its folder on your Yandex Disk. This includes notes, due dates, reminders, deletion records, an app-specific device ID and operation numbers. Automatic sync may run in the background. Sync is not end-to-end encrypted. Yandex services are covered by the Yandex privacy policy.';

  @override
  String get privacyHeading3 => 'Retention and deletion';

  @override
  String get privacyBody3 =>
      'Deleting a task does not erase its history. Signing out stops sync but keeps tasks and their account association. To remove all data, stop sync on all devices, clear SvoiDo storage in Android, then separately delete the app folder and empty its entries from Yandex Disk trash. Delete your backups and exports as well. Standard JSON and CSV files are not encrypted. Password-protected backups are encrypted on the device. The password is not saved. Imported entries are stored with your other tasks.';

  @override
  String get privacyHeading4 => 'Website and updates';

  @override
  String get privacyBody4 =>
      'When you visit the site, check for updates or download an APK, GitHub infrastructure receives your IP address, request time, resource path and technical browser or app headers to deliver files and protect the service. In the website version, checks can run automatically at startup and downloads can run on unmetered networks. Task contents are not sent for these purposes. The provider sets its network log retention periods. RuStore manages updates for its version. A manual check opens the app page in RuStore. Date recognition processes task text locally.';

  @override
  String get privacyHeading5 => 'Author and privacy questions';

  @override
  String get privacyBody5 =>
      'SvoiDo is by MagisterGudvin. The app and site use no advertising trackers or third-party behavioral analytics. For privacy questions, use the author’s GitHub profile @MagisterGudvin. Never include personal data, tokens, backups or task contents in public requests.';

  @override
  String get chooseIcon => 'Choose an icon';

  @override
  String get saveTask => 'Save task';

  @override
  String get saveName => 'Save name';

  @override
  String get groupMenu => 'Select group';

  @override
  String get chooseList => 'Select list';

  @override
  String get more => 'More';

  @override
  String get openTask => 'Open task';

  @override
  String get edit => 'Edit';

  @override
  String get getStarted => 'Get started';

  @override
  String get chooseProfile => 'Choose a profile';

  @override
  String get cloudProfile => 'Cloud profile';

  @override
  String get worksOffline => 'Works offline';

  @override
  String get noAccountNeeded => 'No account needed';

  @override
  String get storedOnDevice => 'Your tasks stay on this device.';

  @override
  String get cloudDetails => 'About cloud sync';

  @override
  String get manageLists => 'Manage lists';

  @override
  String get finishManagingLists => 'Finish editing lists';

  @override
  String get accent => 'Accent colour';

  @override
  String get background => 'Background';

  @override
  String get cardOpacity => 'Card opacity';

  @override
  String get inheritAppearance => 'Use app appearance';

  @override
  String get listAppearance => 'List appearance';

  @override
  String get theme => 'Theme';

  @override
  String get lavender => 'Lavender';

  @override
  String get blue => 'Blue';

  @override
  String get mint => 'Mint';

  @override
  String get amber => 'Amber';

  @override
  String get coral => 'Coral';

  @override
  String get orchid => 'Orchid';

  @override
  String get leaves => 'Summer meadow';

  @override
  String get stars => 'Moonlit lake';

  @override
  String get contours => 'Sunset at sea';

  @override
  String get mountains => 'Snowy peaks';

  @override
  String get orbits => 'Saturn';

  @override
  String get plain => 'Solid colour';

  @override
  String dayHeadingDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMMEEEEd(
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get addStep => 'Add a step';

  @override
  String get editStep => 'Edit step';

  @override
  String get deleteList => 'Delete list';

  @override
  String get restoreList => 'Restore list';

  @override
  String get moveListToTrash => 'Move this list and its tasks to the trash?';

  @override
  String get listTemplates => 'List templates';

  @override
  String get templateTasks => 'One task per line';

  @override
  String get longTask => 'Each task can have up to 500 characters';

  @override
  String get homeTemplate => 'Home and family';

  @override
  String get homeTasks =>
      'Plan meals for the week\nCheck household supplies\nMake a shopping list';

  @override
  String get parentsTemplate => 'Parenting';

  @override
  String get parentsTasks =>
      'Check the child’s schedule\nPack for tomorrow\nPlan a family day out';

  @override
  String get fitnessTemplate => 'Fitness and nutrition';

  @override
  String get fitnessTasks =>
      'Choose workout days\nPack workout clothes\nPlan meals for the day';

  @override
  String get projectTemplate => 'Personal projects';

  @override
  String get projectTasks =>
      'Describe the desired outcome\nChoose a small first step\nSet a time to review progress';

  @override
  String get booksTemplate => 'Books and learning';

  @override
  String get booksTasks =>
      'Choose a book or course\nRead the first chapter\nWrite down one idea to try';

  @override
  String get billsTemplate => 'Household bills';

  @override
  String get billsTasks =>
      'Submit meter readings\nPay utility bills\nCheck the internet bill';
}
