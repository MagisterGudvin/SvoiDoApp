import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'strings_en.dart';
import 'strings_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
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
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings? of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings);
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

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
  ];

  /// No description provided for @selectTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Select a task from the list'**
  String get selectTaskHint;

  /// No description provided for @taskCompleted.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get taskCompleted;

  /// No description provided for @tasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get tasksCompleted;

  /// No description provided for @recoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Recover tasks from a copy saved before syncing with Disk.'**
  String get recoveryHint;

  /// No description provided for @appearanceHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the theme, background, colors and list tabs.'**
  String get appearanceHint;

  /// No description provided for @languageHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the language for menus and actions.'**
  String get languageHint;

  /// No description provided for @transferHint.
  ///
  /// In en, this message translates to:
  /// **'Import tasks from a file or save a copy.'**
  String get transferHint;

  /// No description provided for @smartHint.
  ///
  /// In en, this message translates to:
  /// **'Suggest dates and times from titles such as “tomorrow at 9:00”.'**
  String get smartHint;

  /// No description provided for @keepListHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the same list for the next task.'**
  String get keepListHint;

  /// No description provided for @reviewHintSettings.
  ///
  /// In en, this message translates to:
  /// **'In My Day, show the morning plan from 5 am to noon and the daily summary from 6 pm to midnight.'**
  String get reviewHintSettings;

  /// No description provided for @reviewChanged.
  ///
  /// In en, this message translates to:
  /// **'The day or tasks have changed. Check the list before moving tasks.'**
  String get reviewChanged;

  /// No description provided for @partTimesHint.
  ///
  /// In en, this message translates to:
  /// **'Set the times used for morning, afternoon, evening and night.'**
  String get partTimesHint;

  /// No description provided for @dataHint.
  ///
  /// In en, this message translates to:
  /// **'View task statistics and storage usage.'**
  String get dataHint;

  /// No description provided for @widgetListHint.
  ///
  /// In en, this message translates to:
  /// **'Choose where to save tasks added from the widget.'**
  String get widgetListHint;

  /// No description provided for @privacyHint.
  ///
  /// In en, this message translates to:
  /// **'Learn where data is stored and what is shared during sync.'**
  String get privacyHint;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// No description provided for @allTab.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allTab;

  /// No description provided for @tabsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tabs and lists'**
  String get tabsTitle;

  /// No description provided for @tabsOrder.
  ///
  /// In en, this message translates to:
  /// **'Change order'**
  String get tabsOrder;

  /// No description provided for @tabsPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get tabsPin;

  /// No description provided for @tabsUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get tabsUnpin;

  /// No description provided for @tabRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get tabRename;

  /// No description provided for @tabIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon and color'**
  String get tabIcon;

  /// No description provided for @tabCounts.
  ///
  /// In en, this message translates to:
  /// **'Task counts'**
  String get tabCounts;

  /// No description provided for @tabIcons.
  ///
  /// In en, this message translates to:
  /// **'Tab icons'**
  String get tabIcons;

  /// No description provided for @tabStart.
  ///
  /// In en, this message translates to:
  /// **'Start tab'**
  String get tabStart;

  /// No description provided for @tabRecent.
  ///
  /// In en, this message translates to:
  /// **'Last opened'**
  String get tabRecent;

  /// No description provided for @tabShow.
  ///
  /// In en, this message translates to:
  /// **'Show tab'**
  String get tabShow;

  /// No description provided for @tabHide.
  ///
  /// In en, this message translates to:
  /// **'Hide tab'**
  String get tabHide;

  /// No description provided for @findList.
  ///
  /// In en, this message translates to:
  /// **'Search lists'**
  String get findList;

  /// No description provided for @listsMenu.
  ///
  /// In en, this message translates to:
  /// **'List management'**
  String get listsMenu;

  /// No description provided for @autoCopies.
  ///
  /// In en, this message translates to:
  /// **'Automatic backups'**
  String get autoCopies;

  /// No description provided for @autoExplain.
  ///
  /// In en, this message translates to:
  /// **'Once a day Android saves unencrypted JSON in the local folder you choose. This includes tasks, lists, steps and attachments, including trash. Limit — 16 MB. Only older, unchanged automatic backups in this folder are removed after the new copy is verified. Manual backups are kept.'**
  String get autoExplain;

  /// No description provided for @autoKeep.
  ///
  /// In en, this message translates to:
  /// **'Backups to keep'**
  String get autoKeep;

  /// No description provided for @autoSelect.
  ///
  /// In en, this message translates to:
  /// **'Choose folder and enable'**
  String get autoSelect;

  /// No description provided for @autoDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable and keep files'**
  String get autoDisable;

  /// No description provided for @autoFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup could not finish. Check folder access, free space and backup size.'**
  String get autoFailed;

  /// No description provided for @autoPending.
  ///
  /// In en, this message translates to:
  /// **'First backup scheduled'**
  String get autoPending;

  /// No description provided for @autoOff.
  ///
  /// In en, this message translates to:
  /// **'Automatic backups are off'**
  String get autoOff;

  /// No description provided for @taskTimer.
  ///
  /// In en, this message translates to:
  /// **'Task timer'**
  String get taskTimer;

  /// No description provided for @startExecution.
  ///
  /// In en, this message translates to:
  /// **'Start task'**
  String get startExecution;

  /// No description provided for @timerLocal.
  ///
  /// In en, this message translates to:
  /// **'On this device · {n} min'**
  String timerLocal(Object n);

  /// No description provided for @taskDuration.
  ///
  /// In en, this message translates to:
  /// **'Time estimate'**
  String get taskDuration;

  /// No description provided for @localEstimate.
  ///
  /// In en, this message translates to:
  /// **'Only on this device. Leave blank to clear.'**
  String get localEstimate;

  /// No description provided for @durationSum.
  ///
  /// In en, this message translates to:
  /// **'About {h} h {m} min'**
  String durationSum(Object h, Object m);

  /// No description provided for @timeCoverage.
  ///
  /// In en, this message translates to:
  /// **'Estimated — {count} of {total}'**
  String timeCoverage(Object count, Object total);

  /// No description provided for @noEstimate.
  ///
  /// In en, this message translates to:
  /// **'No estimates yet'**
  String get noEstimate;

  /// No description provided for @completedHere.
  ///
  /// In en, this message translates to:
  /// **'Completed on this device'**
  String get completedHere;

  /// No description provided for @historyScope.
  ///
  /// In en, this message translates to:
  /// **'Since 0.17. Counts the last local completion of each completed task outside the trash.'**
  String get historyScope;

  /// No description provided for @thisWeekStats.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeekStats;

  /// No description provided for @thisMonthStats.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonthStats;

  /// No description provided for @weekTrend.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get weekTrend;

  /// No description provided for @syncDate.
  ///
  /// In en, this message translates to:
  /// **'Last successful sync'**
  String get syncDate;

  /// No description provided for @clearOldViews.
  ///
  /// In en, this message translates to:
  /// **'Clear viewer copies older than 24 hours'**
  String get clearOldViews;

  /// No description provided for @viewsCleared.
  ///
  /// In en, this message translates to:
  /// **'Old viewer copies cleared'**
  String get viewsCleared;

  /// No description provided for @viewsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear all viewer copies'**
  String get viewsFailed;

  /// No description provided for @backupDate.
  ///
  /// In en, this message translates to:
  /// **'Last backup saved from this device'**
  String get backupDate;

  /// No description provided for @taskStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get taskStats;

  /// No description provided for @openByList.
  ///
  /// In en, this message translates to:
  /// **'Open tasks by list'**
  String get openByList;

  /// No description provided for @lateCount.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get lateCount;

  /// No description provided for @diskPaired.
  ///
  /// In en, this message translates to:
  /// **'Workspace linked to Disk'**
  String get diskPaired;

  /// No description provided for @diskLocal.
  ///
  /// In en, this message translates to:
  /// **'Local workspace'**
  String get diskLocal;

  /// No description provided for @partTimes.
  ///
  /// In en, this message translates to:
  /// **'Suggested times'**
  String get partTimes;

  /// No description provided for @partMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get partMorning;

  /// No description provided for @partAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get partAfternoon;

  /// No description provided for @partEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get partEvening;

  /// No description provided for @partNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get partNight;

  /// No description provided for @sessionSaved.
  ///
  /// In en, this message translates to:
  /// **'Tasks created'**
  String get sessionSaved;

  /// No description provided for @csvExternal.
  ///
  /// In en, this message translates to:
  /// **'CSV from another app'**
  String get csvExternal;

  /// No description provided for @csvHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 5,000 UTF-8 rows with headers. Use commas, semicolons or tabs. Lists in the file are imported into separate lists.'**
  String get csvHint;

  /// No description provided for @csvIgnore.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get csvIgnore;

  /// No description provided for @csvInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the CSV columns. Use YYYY-MM-DD or DD.MM.YYYY dates, HH:MM times and yes or no flags.'**
  String get csvInvalid;

  /// No description provided for @oneTask.
  ///
  /// In en, this message translates to:
  /// **'One task'**
  String get oneTask;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get focusStart;

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusContinue.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get focusContinue;

  /// No description provided for @focusStop.
  ///
  /// In en, this message translates to:
  /// **'Stop timer'**
  String get focusStop;

  /// No description provided for @focusNext.
  ///
  /// In en, this message translates to:
  /// **'Next task'**
  String get focusNext;

  /// No description provided for @focusLater.
  ///
  /// In en, this message translates to:
  /// **'Plan for tomorrow'**
  String get focusLater;

  /// No description provided for @stopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get stopwatch;

  /// No description provided for @focusBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get focusBreak;

  /// No description provided for @focusMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes (1–1440)'**
  String get focusMinutes;

  /// No description provided for @focusOther.
  ///
  /// In en, this message translates to:
  /// **'Another session is active'**
  String get focusOther;

  /// No description provided for @focusEnd.
  ///
  /// In en, this message translates to:
  /// **'Time is up'**
  String get focusEnd;

  /// No description provided for @reviewDay.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening reviews'**
  String get reviewDay;

  /// No description provided for @planMorning.
  ///
  /// In en, this message translates to:
  /// **'Plan the day'**
  String get planMorning;

  /// No description provided for @moveTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Move to tomorrow’s plan'**
  String get moveTomorrow;

  /// No description provided for @dayProgress.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get dayProgress;

  /// No description provided for @reviewHint.
  ///
  /// In en, this message translates to:
  /// **'Due dates and reminders will stay the same.'**
  String get reviewHint;

  /// No description provided for @beforeLunch.
  ///
  /// In en, this message translates to:
  /// **'Before noon'**
  String get beforeLunch;

  /// No description provided for @quickWidget.
  ///
  /// In en, this message translates to:
  /// **'New task widget'**
  String get quickWidget;

  /// No description provided for @quickWidgetHelp.
  ///
  /// In en, this message translates to:
  /// **'Add the New task widget to your Android home screen, then choose its list here.'**
  String get quickWidgetHelp;

  /// No description provided for @protectedBackup.
  ///
  /// In en, this message translates to:
  /// **'Password-protected backup'**
  String get protectedBackup;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get backupPassword;

  /// No description provided for @confirmBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get confirmBackupPassword;

  /// No description provided for @backupWarning.
  ///
  /// In en, this message translates to:
  /// **'Use 12 to 512 characters. If you lose your password, you cannot recover the backup. Requires Android 8 or later.'**
  String get backupWarning;

  /// No description provided for @unlockBackup.
  ///
  /// In en, this message translates to:
  /// **'Open backup'**
  String get unlockBackup;

  /// No description provided for @badPassword.
  ///
  /// In en, this message translates to:
  /// **'Cannot open backup. Check your password, file version and integrity.'**
  String get badPassword;

  /// No description provided for @backupUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Protected backups require Android 8 or later.'**
  String get backupUnsupported;

  /// No description provided for @backupSafety.
  ///
  /// In en, this message translates to:
  /// **'We recommend backing up your current data before import.'**
  String get backupSafety;

  /// No description provided for @importText.
  ///
  /// In en, this message translates to:
  /// **'Text and Markdown'**
  String get importText;

  /// No description provided for @readClipboard.
  ///
  /// In en, this message translates to:
  /// **'From clipboard'**
  String get readClipboard;

  /// No description provided for @textLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to 500 lines of 500 characters each, UTF-8. Select the lines to add.'**
  String get textLimit;

  /// No description provided for @badText.
  ///
  /// In en, this message translates to:
  /// **'Check encoding and list length. Use non-empty UTF-8 text up to 500 lines and 1 MB.'**
  String get badText;

  /// No description provided for @saveBatch.
  ///
  /// In en, this message translates to:
  /// **'Create tasks'**
  String get saveBatch;

  /// No description provided for @dataLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get dataLists;

  /// No description provided for @dataSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get dataSteps;

  /// No description provided for @dataDb.
  ///
  /// In en, this message translates to:
  /// **'SQLite database'**
  String get dataDb;

  /// No description provided for @dataPhotos.
  ///
  /// In en, this message translates to:
  /// **'Background photos'**
  String get dataPhotos;

  /// No description provided for @dataCache.
  ///
  /// In en, this message translates to:
  /// **'Temporary files'**
  String get dataCache;

  /// No description provided for @reasonLate.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get reasonLate;

  /// No description provided for @reasonDue.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get reasonDue;

  /// No description provided for @reasonYesterday.
  ///
  /// In en, this message translates to:
  /// **'On yesterday’s plan'**
  String get reasonYesterday;

  /// No description provided for @reasonRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get reasonRepeat;

  /// No description provided for @reasonOpen.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get reasonOpen;

  /// No description provided for @myDataTitle.
  ///
  /// In en, this message translates to:
  /// **'My data'**
  String get myDataTitle;

  /// No description provided for @dataTasks.
  ///
  /// In en, this message translates to:
  /// **'Active tasks'**
  String get dataTasks;

  /// No description provided for @dataDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get dataDone;

  /// No description provided for @dataFiles.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get dataFiles;

  /// No description provided for @dataNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get dataNotes;

  /// No description provided for @dataDeleted.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get dataDeleted;

  /// No description provided for @smartInput.
  ///
  /// In en, this message translates to:
  /// **'Smart suggestions'**
  String get smartInput;

  /// No description provided for @keepList.
  ///
  /// In en, this message translates to:
  /// **'Keep list for consecutive tasks'**
  String get keepList;

  /// No description provided for @pasteList.
  ///
  /// In en, this message translates to:
  /// **'Paste a list'**
  String get pasteList;

  /// No description provided for @separateTasks.
  ///
  /// In en, this message translates to:
  /// **'Separate tasks'**
  String get separateTasks;

  /// No description provided for @singleNote.
  ///
  /// In en, this message translates to:
  /// **'One task with a note'**
  String get singleNote;

  /// No description provided for @withSteps.
  ///
  /// In en, this message translates to:
  /// **'Task with steps'**
  String get withSteps;

  /// No description provided for @repeatedLine.
  ///
  /// In en, this message translates to:
  /// **'Repeated line'**
  String get repeatedLine;

  /// No description provided for @checkAppUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkAppUpdate;

  /// No description provided for @updatePolicy.
  ///
  /// In en, this message translates to:
  /// **'Automatic downloads on unmetered networks.'**
  String get updatePolicy;

  /// No description provided for @verifyingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Verifying update…'**
  String get verifyingUpdate;

  /// No description provided for @appCurrent.
  ///
  /// In en, this message translates to:
  /// **'No updates available'**
  String get appCurrent;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailable;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Update ready'**
  String get updateReady;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateSize.
  ///
  /// In en, this message translates to:
  /// **'{mb} MB'**
  String updateSize(int mb);

  /// No description provided for @downloadUpdate.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadUpdate;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading SvoiDo update…'**
  String get downloadingUpdate;

  /// No description provided for @installUpdate.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get installUpdate;

  /// No description provided for @installNotice.
  ///
  /// In en, this message translates to:
  /// **'Save any pending edits. Android will ask you to confirm installation.'**
  String get installNotice;

  /// No description provided for @allowInstaller.
  ///
  /// In en, this message translates to:
  /// **'Allow installs from SvoiDo in Android settings, then tap Install again.'**
  String get allowInstaller;

  /// No description provided for @updateRejected.
  ///
  /// In en, this message translates to:
  /// **'APK verification failed. Installation cancelled.'**
  String get updateRejected;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the app. Check your connection and storage and try again.'**
  String get updateFailed;

  /// No description provided for @navLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get navLists;

  /// No description provided for @navPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTime;

  /// No description provided for @undoClock.
  ///
  /// In en, this message translates to:
  /// **'Undo for {seconds}s'**
  String undoClock(int seconds);

  /// No description provided for @listTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task} other{{count} tasks}}'**
  String listTotal(int count);

  /// No description provided for @msTitle.
  ///
  /// In en, this message translates to:
  /// **'Import from Microsoft To Do'**
  String get msTitle;

  /// No description provided for @msHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose JSON from export-todo.ps1. You can select lists before importing.'**
  String get msHelp;

  /// No description provided for @msChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose lists'**
  String get msChoose;

  /// No description provided for @msAll.
  ///
  /// In en, this message translates to:
  /// **'All lists'**
  String get msAll;

  /// No description provided for @msReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get msReview;

  /// No description provided for @msCount.
  ///
  /// In en, this message translates to:
  /// **'Tasks in list — {count}'**
  String msCount(Object count);

  /// No description provided for @msFields.
  ///
  /// In en, this message translates to:
  /// **'Titles, notes, due dates, importance, completion and steps are included. HTML stays as plain text. Attachments, recurrence, reminders and My Day are excluded.'**
  String get msFields;

  /// No description provided for @msNotice.
  ///
  /// In en, this message translates to:
  /// **'Existing entries will stay unchanged. New tasks will join the SvoiDo sync queue. Microsoft To Do will stay unchanged.'**
  String get msNotice;

  /// No description provided for @msInvalid.
  ///
  /// In en, this message translates to:
  /// **'Cannot verify the Microsoft To Do export. Choose a complete JSON file from export-todo.ps1. List names must be at most 160 characters, task and step titles at most 500.'**
  String get msInvalid;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the import. Changes were rolled back.'**
  String get importFailed;

  /// No description provided for @sharePreview.
  ///
  /// In en, this message translates to:
  /// **'Create a task from text'**
  String get sharePreview;

  /// No description provided for @sharedSaved.
  ///
  /// In en, this message translates to:
  /// **'Task created'**
  String get sharedSaved;

  /// No description provided for @shareInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose text or a link up to 32,000 characters without attachments.'**
  String get shareInvalid;

  /// No description provided for @widgetSetup.
  ///
  /// In en, this message translates to:
  /// **'Open SvoiDo and choose a profile'**
  String get widgetSetup;

  /// No description provided for @bytesUnit.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get bytesUnit;

  /// No description provided for @kiloUnit.
  ///
  /// In en, this message translates to:
  /// **'KB'**
  String get kiloUnit;

  /// No description provided for @megaUnit.
  ///
  /// In en, this message translates to:
  /// **'MB'**
  String get megaUnit;

  /// No description provided for @attachmentHeader.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachmentHeader;

  /// No description provided for @addFile.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get addFile;

  /// No description provided for @attachmentLocal.
  ///
  /// In en, this message translates to:
  /// **'Up to 5 MB per file. Attachments are saved immediately on this device and included in JSON backups. They are not synced to Yandex Disk.'**
  String get attachmentLocal;

  /// No description provided for @fileOpen.
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get fileOpen;

  /// No description provided for @fileSave.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get fileSave;

  /// No description provided for @fileDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete attachment?'**
  String get fileDelete;

  /// No description provided for @fileDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'The original file will be kept.'**
  String get fileDeleteHint;

  /// No description provided for @fileError.
  ///
  /// In en, this message translates to:
  /// **'Could not read or save the file. Check its format and available space.'**
  String get fileError;

  /// No description provided for @fileExists.
  ///
  /// In en, this message translates to:
  /// **'This file is already attached.'**
  String get fileExists;

  /// No description provided for @fileBig.
  ///
  /// In en, this message translates to:
  /// **'Choose an attachment up to 5 MB.'**
  String get fileBig;

  /// No description provided for @fileViewer.
  ///
  /// In en, this message translates to:
  /// **'No app can open this file. You can save a copy.'**
  String get fileViewer;

  /// No description provided for @fileSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved'**
  String get fileSaved;

  /// No description provided for @dataTransfer.
  ///
  /// In en, this message translates to:
  /// **'Import and export'**
  String get dataTransfer;

  /// No description provided for @fileBackup.
  ///
  /// In en, this message translates to:
  /// **'JSON backup'**
  String get fileBackup;

  /// No description provided for @backupHelp.
  ///
  /// In en, this message translates to:
  /// **'Groups, lists, tasks, steps and attachments, including trash. No profile, settings or tokens.'**
  String get backupHelp;

  /// No description provided for @fileCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get fileCsv;

  /// No description provided for @csvHelp.
  ///
  /// In en, this message translates to:
  /// **'Editable table without attachments. Keep headers and IDs to import it back.'**
  String get csvHelp;

  /// No description provided for @fileImport.
  ///
  /// In en, this message translates to:
  /// **'Import from file'**
  String get fileImport;

  /// No description provided for @importHelp.
  ///
  /// In en, this message translates to:
  /// **'SvoiDo JSON or CSV. Review the contents before importing.'**
  String get importHelp;

  /// No description provided for @filePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Standard JSON and CSV files are not encrypted. Save them in a secure place. Maximum file size is 16 MB.'**
  String get filePrivacy;

  /// No description provided for @importPreview.
  ///
  /// In en, this message translates to:
  /// **'Review import'**
  String get importPreview;

  /// No description provided for @importSummary.
  ///
  /// In en, this message translates to:
  /// **'Groups — {groups}\nLists — {lists}\nTasks — {tasks}\nSteps — {steps}\nAttachments — {files}\nDuplicates skipped — {skipped}'**
  String importSummary(
    Object files,
    Object groups,
    Object lists,
    Object skipped,
    Object steps,
    Object tasks,
  );

  /// No description provided for @importNotice.
  ///
  /// In en, this message translates to:
  /// **'Existing records are kept. Imported reminders and repeats will be active. New tasks join the sync queue.'**
  String get importNotice;

  /// No description provided for @importNow.
  ///
  /// In en, this message translates to:
  /// **'Add records'**
  String get importNow;

  /// No description provided for @importComplete.
  ///
  /// In en, this message translates to:
  /// **'Records added — {count}'**
  String importComplete(Object count);

  /// No description provided for @importInvalid.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the SvoiDo file. Data was not changed.'**
  String get importInvalid;

  /// No description provided for @importLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit of 16 MB and 50,000 records. Choose CSV to transfer without attachments.'**
  String get importLimit;

  /// No description provided for @importAgain.
  ///
  /// In en, this message translates to:
  /// **'Data has changed. Select the file again.'**
  String get importAgain;

  /// No description provided for @automaticSync.
  ///
  /// In en, this message translates to:
  /// **'Automatic sync'**
  String get automaticSync;

  /// No description provided for @autoHelp.
  ///
  /// In en, this message translates to:
  /// **'About every 15 minutes. Android may delay a run.'**
  String get autoHelp;

  /// No description provided for @autoFirst.
  ///
  /// In en, this message translates to:
  /// **'Confirm the first manual sync to enable this.'**
  String get autoFirst;

  /// No description provided for @wifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi only'**
  String get wifiOnly;

  /// No description provided for @wifiHelp.
  ///
  /// In en, this message translates to:
  /// **'For both manual and automatic task sync'**
  String get wifiHelp;

  /// No description provided for @wifiWait.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi-Fi with internet access to sync.'**
  String get wifiWait;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Sync is already running. Try again later.'**
  String get syncRunning;

  /// No description provided for @autoOk.
  ///
  /// In en, this message translates to:
  /// **'Last background sync completed'**
  String get autoOk;

  /// No description provided for @autoFail.
  ///
  /// In en, this message translates to:
  /// **'Background sync failed. Check your connection and account.'**
  String get autoFail;

  /// No description provided for @localData.
  ///
  /// In en, this message translates to:
  /// **'On-device storage'**
  String get localData;

  /// No description provided for @diskSettings.
  ///
  /// In en, this message translates to:
  /// **'Account and sync'**
  String get diskSettings;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Pre-sync backup'**
  String get recoveryTitle;

  /// No description provided for @recoverGroup.
  ///
  /// In en, this message translates to:
  /// **'Recovered from backup'**
  String get recoverGroup;

  /// No description provided for @recoveryEmpty.
  ///
  /// In en, this message translates to:
  /// **'A backup is created at the first merge with Disk. There is nothing to recover yet.'**
  String get recoveryEmpty;

  /// No description provided for @recoveryDone.
  ///
  /// In en, this message translates to:
  /// **'Copies were added to the Recovered from backup group.'**
  String get recoveryDone;

  /// No description provided for @recoveryError.
  ///
  /// In en, this message translates to:
  /// **'Recovery failed. Current data is unchanged.'**
  String get recoveryError;

  /// No description provided for @recoveryHelp.
  ///
  /// In en, this message translates to:
  /// **'Creates a separate group and keeps current tasks. Trash, reminders, repeat rules and My Day flags are excluded. New copies join the sync queue.'**
  String get recoveryHelp;

  /// No description provided for @recoveryCount.
  ///
  /// In en, this message translates to:
  /// **'Tasks — {tasks}, steps — {steps}.'**
  String recoveryCount(Object steps, Object tasks);

  /// No description provided for @recoverCopies.
  ///
  /// In en, this message translates to:
  /// **'Add copies'**
  String get recoverCopies;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'Queued records — {count}'**
  String syncPending(Object count);

  /// No description provided for @syncFull.
  ///
  /// In en, this message translates to:
  /// **'Disk is full. Changes remain queued.'**
  String get syncFull;

  /// No description provided for @syncRate.
  ///
  /// In en, this message translates to:
  /// **'Disk has limited requests. Try syncing later.'**
  String get syncRate;

  /// No description provided for @syncInvalid.
  ///
  /// In en, this message translates to:
  /// **'The journal is incomplete, damaged or too large. Sync stopped.'**
  String get syncInvalid;

  /// No description provided for @syncWrong.
  ///
  /// In en, this message translates to:
  /// **'These tasks belong to another Yandex ID. Sign in with the original account.'**
  String get syncWrong;

  /// No description provided for @syncResult.
  ///
  /// In en, this message translates to:
  /// **'Journal records sent — {sent}, received — {received}.'**
  String syncResult(Object received, Object sent);

  /// No description provided for @syncConfirm.
  ///
  /// In en, this message translates to:
  /// **'Tasks on this device — {tasks}. Lists — {lists}. Includes trash. Change history, including notes and deleted entries, will be stored on Yandex Disk without end-to-end encryption. This workspace will be linked to the selected account even after sign-out.'**
  String syncConfirm(Object lists, Object tasks);

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge tasks?'**
  String get syncTitle;

  /// No description provided for @mergeAction.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get mergeAction;

  /// No description provided for @syncNowShort.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNowShort;

  /// No description provided for @autoSyncShort.
  ///
  /// In en, this message translates to:
  /// **'Auto sync'**
  String get autoSyncShort;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @authTimeout.
  ///
  /// In en, this message translates to:
  /// **'Request timed out. Try again or continue offline.'**
  String get authTimeout;

  /// No description provided for @accountIntro.
  ///
  /// In en, this message translates to:
  /// **'Connect Yandex ID. Start the first sync manually.'**
  String get accountIntro;

  /// No description provided for @accountConnected.
  ///
  /// In en, this message translates to:
  /// **'Yandex ID connected'**
  String get accountConnected;

  /// No description provided for @accountLocal.
  ///
  /// In en, this message translates to:
  /// **'The access check only reads folder metadata. Sync merges lists, tasks and steps across your devices.'**
  String get accountLocal;

  /// No description provided for @diskListingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not list files on Disk.'**
  String get diskListingFailed;

  /// No description provided for @diskDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download changes.'**
  String get diskDownloadFailed;

  /// No description provided for @diskUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not upload changes.'**
  String get diskUploadFailed;

  /// No description provided for @diskFolderMissing.
  ///
  /// In en, this message translates to:
  /// **'App folder not found. Check Disk access and the app folder permission in Yandex ID.'**
  String get diskFolderMissing;

  /// No description provided for @diskFileMissing.
  ///
  /// In en, this message translates to:
  /// **'A sync file or folder is missing. Check the app folder on Disk before retrying.'**
  String get diskFileMissing;

  /// No description provided for @diskLocked.
  ///
  /// In en, this message translates to:
  /// **'Disk is temporarily read-only. Try syncing later.'**
  String get diskLocked;

  /// No description provided for @diskRequest.
  ///
  /// In en, this message translates to:
  /// **'Disk rejected the request.'**
  String get diskRequest;

  /// No description provided for @diskResponse.
  ///
  /// In en, this message translates to:
  /// **'Could not read the Disk response. Sync stopped.'**
  String get diskResponse;

  /// No description provided for @diskConflict.
  ///
  /// In en, this message translates to:
  /// **'Disk reported a conflict. Check the app folder and retry.'**
  String get diskConflict;

  /// No description provided for @diskUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Disk is temporarily unavailable. Please retry later.'**
  String get diskUnavailable;

  /// No description provided for @diskCheck.
  ///
  /// In en, this message translates to:
  /// **'Check Disk access'**
  String get diskCheck;

  /// No description provided for @diskOk.
  ///
  /// In en, this message translates to:
  /// **'App folder accessible'**
  String get diskOk;

  /// No description provided for @accountExit.
  ///
  /// In en, this message translates to:
  /// **'Sign out on this device'**
  String get accountExit;

  /// No description provided for @accountExpired.
  ///
  /// In en, this message translates to:
  /// **'Access expired or was revoked. Sign in again.'**
  String get accountExpired;

  /// No description provided for @accountNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach Yandex. Check your connection.'**
  String get accountNetwork;

  /// No description provided for @accountDenied.
  ///
  /// In en, this message translates to:
  /// **'Access denied. Check app permissions in Yandex ID.'**
  String get accountDenied;

  /// No description provided for @accountError.
  ///
  /// In en, this message translates to:
  /// **'Request failed. Please try again.'**
  String get accountError;

  /// No description provided for @accountStorage.
  ///
  /// In en, this message translates to:
  /// **'Secure storage is unavailable. Try signing out and signing in again.'**
  String get accountStorage;

  /// No description provided for @accountRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry check'**
  String get accountRetry;

  /// No description provided for @accountCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in cancelled'**
  String get accountCancelled;

  /// No description provided for @separateStyles.
  ///
  /// In en, this message translates to:
  /// **'Separate styles'**
  String get separateStyles;

  /// No description provided for @separateHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose colours, background and opacity for each theme. Turning this off applies the selected style to both themes.'**
  String get separateHelp;

  /// No description provided for @lightStyle.
  ///
  /// In en, this message translates to:
  /// **'Light style'**
  String get lightStyle;

  /// No description provided for @darkStyle.
  ///
  /// In en, this message translates to:
  /// **'Dark style'**
  String get darkStyle;

  /// No description provided for @iconSet.
  ///
  /// In en, this message translates to:
  /// **'Icons'**
  String get iconSet;

  /// No description provided for @emojiSet.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get emojiSet;

  /// No description provided for @iconSearch.
  ///
  /// In en, this message translates to:
  /// **'Search icons and emoji'**
  String get iconSearch;

  /// No description provided for @iconDefault.
  ///
  /// In en, this message translates to:
  /// **'Default icon'**
  String get iconDefault;

  /// No description provided for @iconAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get iconAll;

  /// No description provided for @iconTint.
  ///
  /// In en, this message translates to:
  /// **'Icon colour'**
  String get iconTint;

  /// No description provided for @iconHomeGroup.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get iconHomeGroup;

  /// No description provided for @iconWorkGroup.
  ///
  /// In en, this message translates to:
  /// **'Work & study'**
  String get iconWorkGroup;

  /// No description provided for @iconShopGroup.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get iconShopGroup;

  /// No description provided for @iconTripGroup.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get iconTripGroup;

  /// No description provided for @iconLifeGroup.
  ///
  /// In en, this message translates to:
  /// **'Interests'**
  String get iconLifeGroup;

  /// No description provided for @iconUseEmoji.
  ///
  /// In en, this message translates to:
  /// **'Use this emoji'**
  String get iconUseEmoji;

  /// No description provided for @fontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get fontSizeLabel;

  /// No description provided for @rowDensity.
  ///
  /// In en, this message translates to:
  /// **'List spacing'**
  String get rowDensity;

  /// No description provided for @tightRows.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get tightRows;

  /// No description provided for @normalRows.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get normalRows;

  /// No description provided for @roomyRows.
  ///
  /// In en, this message translates to:
  /// **'Spacious'**
  String get roomyRows;

  /// No description provided for @textHelp.
  ///
  /// In en, this message translates to:
  /// **'Adjusts text relative to the system size.'**
  String get textHelp;

  /// No description provided for @glyphHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get glyphHome;

  /// No description provided for @glyphKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get glyphKitchen;

  /// No description provided for @glyphPet.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get glyphPet;

  /// No description provided for @glyphPlants.
  ///
  /// In en, this message translates to:
  /// **'Plants'**
  String get glyphPlants;

  /// No description provided for @glyphFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get glyphFamily;

  /// No description provided for @glyphClean.
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get glyphClean;

  /// No description provided for @glyphWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get glyphWork;

  /// No description provided for @glyphRocket.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get glyphRocket;

  /// No description provided for @glyphSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get glyphSchool;

  /// No description provided for @glyphBooks.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get glyphBooks;

  /// No description provided for @glyphCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get glyphCode;

  /// No description provided for @glyphIdea.
  ///
  /// In en, this message translates to:
  /// **'Ideas'**
  String get glyphIdea;

  /// No description provided for @glyphCart.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get glyphCart;

  /// No description provided for @glyphBill.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get glyphBill;

  /// No description provided for @glyphGift.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get glyphGift;

  /// No description provided for @glyphWallet.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get glyphWallet;

  /// No description provided for @glyphFood.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get glyphFood;

  /// No description provided for @glyphBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get glyphBank;

  /// No description provided for @glyphTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get glyphTravel;

  /// No description provided for @glyphCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get glyphCar;

  /// No description provided for @glyphBike.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get glyphBike;

  /// No description provided for @glyphCamp.
  ///
  /// In en, this message translates to:
  /// **'Outdoors'**
  String get glyphCamp;

  /// No description provided for @glyphBeach.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get glyphBeach;

  /// No description provided for @glyphTrain.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get glyphTrain;

  /// No description provided for @glyphSport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get glyphSport;

  /// No description provided for @glyphHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get glyphHealth;

  /// No description provided for @glyphStar.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get glyphStar;

  /// No description provided for @glyphMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get glyphMusic;

  /// No description provided for @glyphArt.
  ///
  /// In en, this message translates to:
  /// **'Art'**
  String get glyphArt;

  /// No description provided for @glyphGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get glyphGames;

  /// No description provided for @constellations.
  ///
  /// In en, this message translates to:
  /// **'Northern lights'**
  String get constellations;

  /// No description provided for @checksLabel.
  ///
  /// In en, this message translates to:
  /// **'Cypress grove'**
  String get checksLabel;

  /// No description provided for @customAccent.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get customAccent;

  /// No description provided for @hexError.
  ///
  /// In en, this message translates to:
  /// **'Enter six digits, e.g. #8E75FF'**
  String get hexError;

  /// No description provided for @hueLabel.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hueLabel;

  /// No description provided for @saturationLabel.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturationLabel;

  /// No description provided for @brightnessLabel.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightnessLabel;

  /// No description provided for @patternsLabel.
  ///
  /// In en, this message translates to:
  /// **'Landscapes'**
  String get patternsLabel;

  /// No description provided for @gradientsLabel.
  ///
  /// In en, this message translates to:
  /// **'Gradients'**
  String get gradientsLabel;

  /// No description provided for @imagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get imagesLabel;

  /// No description provided for @galleryLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get galleryLabel;

  /// No description provided for @filesLabel.
  ///
  /// In en, this message translates to:
  /// **'From files'**
  String get filesLabel;

  /// No description provided for @photoError.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG or WebP up to 24 MB and 48 megapixels.'**
  String get photoError;

  /// No description provided for @missingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable. Using the default background.'**
  String get missingPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove background'**
  String get removePhoto;

  /// No description provided for @zoomLabel.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get zoomLabel;

  /// No description provided for @horizontalLabel.
  ///
  /// In en, this message translates to:
  /// **'Horizontal position'**
  String get horizontalLabel;

  /// No description provided for @verticalLabel.
  ///
  /// In en, this message translates to:
  /// **'Vertical position'**
  String get verticalLabel;

  /// No description provided for @blurLabel.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get blurLabel;

  /// No description provided for @shadeLabel.
  ///
  /// In en, this message translates to:
  /// **'Dim'**
  String get shadeLabel;

  /// No description provided for @directionLabel.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get directionLabel;

  /// No description provided for @firstColour.
  ///
  /// In en, this message translates to:
  /// **'First colour'**
  String get firstColour;

  /// No description provided for @secondColour.
  ///
  /// In en, this message translates to:
  /// **'Second colour'**
  String get secondColour;

  /// No description provided for @solidLabel.
  ///
  /// In en, this message translates to:
  /// **'Solid colour'**
  String get solidLabel;

  /// No description provided for @resetStyle.
  ///
  /// In en, this message translates to:
  /// **'Reset appearance'**
  String get resetStyle;

  /// No description provided for @forestLabel.
  ///
  /// In en, this message translates to:
  /// **'Pine forest'**
  String get forestLabel;

  /// No description provided for @cubesLabel.
  ///
  /// In en, this message translates to:
  /// **'Dunes'**
  String get cubesLabel;

  /// No description provided for @wavesLabel.
  ///
  /// In en, this message translates to:
  /// **'Lighthouse'**
  String get wavesLabel;

  /// No description provided for @dotsLabel.
  ///
  /// In en, this message translates to:
  /// **'Valley in bloom'**
  String get dotsLabel;

  /// No description provided for @previewOne.
  ///
  /// In en, this message translates to:
  /// **'Plan the day'**
  String get previewOne;

  /// No description provided for @previewTwo.
  ///
  /// In en, this message translates to:
  /// **'Work on project'**
  String get previewTwo;

  /// No description provided for @previewThree.
  ///
  /// In en, this message translates to:
  /// **'Buy groceries'**
  String get previewThree;

  /// No description provided for @colourNote.
  ///
  /// In en, this message translates to:
  /// **'Controls adapt to keep text readable.'**
  String get colourNote;

  /// No description provided for @gradientViolet.
  ///
  /// In en, this message translates to:
  /// **'Twilight'**
  String get gradientViolet;

  /// No description provided for @gradientSea.
  ///
  /// In en, this message translates to:
  /// **'Lagoon'**
  String get gradientSea;

  /// No description provided for @gradientRose.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get gradientRose;

  /// No description provided for @gradientSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get gradientSky;

  /// No description provided for @gradientPine.
  ///
  /// In en, this message translates to:
  /// **'Moss'**
  String get gradientPine;

  /// No description provided for @gradientBerry.
  ///
  /// In en, this message translates to:
  /// **'Berry'**
  String get gradientBerry;

  /// No description provided for @dayNames.
  ///
  /// In en, this message translates to:
  /// **'Sun,Mon,Tue,Wed,Thu,Fri,Sat'**
  String get dayNames;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @repeatTask.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeatTask;

  /// No description provided for @inHour.
  ///
  /// In en, this message translates to:
  /// **'In an hour'**
  String get inHour;

  /// No description provided for @customTime.
  ///
  /// In en, this message translates to:
  /// **'Pick date and time'**
  String get customTime;

  /// No description provided for @noReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get noReminder;

  /// No description provided for @noRepeat.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get noRepeat;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get weekdays;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @chosenDays.
  ///
  /// In en, this message translates to:
  /// **'Choose weekdays'**
  String get chosenDays;

  /// No description provided for @everyDays.
  ///
  /// In en, this message translates to:
  /// **'Every N days'**
  String get everyDays;

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'Days (1–365)'**
  String get daysCount;

  /// No description provided for @futureTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a future time'**
  String get futureTime;

  /// No description provided for @enableAlerts.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications for SvoiDo in Android settings.'**
  String get enableAlerts;

  /// No description provided for @alarmDelay.
  ///
  /// In en, this message translates to:
  /// **'Android may delay reminders to save battery.'**
  String get alarmDelay;

  /// No description provided for @snooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze 10 min'**
  String get snooze;

  /// No description provided for @interval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get interval;

  /// No description provided for @daysUnit.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get daysUnit;

  /// No description provided for @alarmError.
  ///
  /// In en, this message translates to:
  /// **'Could not update Android reminders. Reopen SvoiDo to retry.'**
  String get alarmError;

  /// No description provided for @suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestions;

  /// No description provided for @addToday.
  ///
  /// In en, this message translates to:
  /// **'Add to My Day'**
  String get addToday;

  /// No description provided for @noSuggestions.
  ///
  /// In en, this message translates to:
  /// **'No other open tasks'**
  String get noSuggestions;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get newest;

  /// No description provided for @byTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get byTitle;

  /// No description provided for @byDay.
  ///
  /// In en, this message translates to:
  /// **'My Day date'**
  String get byDay;

  /// No description provided for @manualOrder.
  ///
  /// In en, this message translates to:
  /// **'Manual order'**
  String get manualOrder;

  /// No description provided for @selectTasks.
  ///
  /// In en, this message translates to:
  /// **'Select tasks'**
  String get selectTasks;

  /// No description provided for @selectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selectedLabel;

  /// No description provided for @bulkDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks deleted'**
  String get bulkDeleted;

  /// No description provided for @applied.
  ///
  /// In en, this message translates to:
  /// **'Tasks updated'**
  String get applied;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'SvoiDo'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Your tasks. Your rules.'**
  String get tagline;

  /// No description provided for @chooseStorage.
  ///
  /// In en, this message translates to:
  /// **'Where would you like to keep your tasks?'**
  String get chooseStorage;

  /// No description provided for @deviceTitle.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get deviceTitle;

  /// No description provided for @deviceBody.
  ///
  /// In en, this message translates to:
  /// **'Start without an account. Your tasks stay available offline.'**
  String get deviceBody;

  /// No description provided for @cloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Yandex Disk'**
  String get cloudTitle;

  /// No description provided for @refreshProfile.
  ///
  /// In en, this message translates to:
  /// **'Refresh name and photo'**
  String get refreshProfile;

  /// No description provided for @localName.
  ///
  /// In en, this message translates to:
  /// **'Local profile name'**
  String get localName;

  /// No description provided for @exitHelp.
  ///
  /// In en, this message translates to:
  /// **'Signing out stops sync and removes the Yandex name and photo from this device. Tasks stay on the device and on Disk.'**
  String get exitHelp;

  /// No description provided for @cloudBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to load your name and photo. You can enable task sync with Disk later.'**
  String get cloudBody;

  /// No description provided for @cloudMessage.
  ///
  /// In en, this message translates to:
  /// **'Yandex sign-in is disabled in this build. Install a build configured with a registered Yandex ID app to sign in. Tasks remain available offline.'**
  String get cloudMessage;

  /// No description provided for @useDevice.
  ///
  /// In en, this message translates to:
  /// **'Continue on this device'**
  String get useDevice;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @saveAppearance.
  ///
  /// In en, this message translates to:
  /// **'Save appearance'**
  String get saveAppearance;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @storageError.
  ///
  /// In en, this message translates to:
  /// **'Could not open your local data.'**
  String get storageError;

  /// No description provided for @taskConflict.
  ///
  /// In en, this message translates to:
  /// **'This task has changed. Copy your edits and reopen it.'**
  String get taskConflict;

  /// No description provided for @largeNote.
  ///
  /// In en, this message translates to:
  /// **'This note is too large to sync. Shorten it before saving.'**
  String get largeNote;

  /// No description provided for @longName.
  ///
  /// In en, this message translates to:
  /// **'Name too long. Combined characters can take several positions.'**
  String get longName;

  /// No description provided for @saveBeforeDelete.
  ///
  /// In en, this message translates to:
  /// **'Save your changes or leave the editor without saving before deleting.'**
  String get saveBeforeDelete;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your changes. Try again.'**
  String get saveError;

  /// No description provided for @localProfile.
  ///
  /// In en, this message translates to:
  /// **'Local profile'**
  String get localProfile;

  /// No description provided for @syncOff.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync is off'**
  String get syncOff;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Title, note or step'**
  String get searchHint;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @keepDraft.
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get keepDraft;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks'**
  String get noResults;

  /// No description provided for @inbox.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get inbox;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'My Day'**
  String get day;

  /// No description provided for @important.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get important;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get planned;

  /// No description provided for @allTasks.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get allTasks;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get done;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get trash;

  /// No description provided for @yourLists.
  ///
  /// In en, this message translates to:
  /// **'My lists'**
  String get yourLists;

  /// No description provided for @noLists.
  ///
  /// In en, this message translates to:
  /// **'No lists yet'**
  String get noLists;

  /// No description provided for @newList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get newList;

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get newGroup;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @listIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get listIcon;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @ungrouped.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get ungrouped;

  /// No description provided for @emptyGroup.
  ///
  /// In en, this message translates to:
  /// **'No lists in this group'**
  String get emptyGroup;

  /// No description provided for @addTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get addTask;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get taskTitle;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks here yet'**
  String get noTasks;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Task details'**
  String get details;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get due;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @nextWeek.
  ///
  /// In en, this message translates to:
  /// **'In a week'**
  String get nextWeek;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get finish;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @markImportant.
  ///
  /// In en, this message translates to:
  /// **'Mark important'**
  String get markImportant;

  /// No description provided for @unmarkImportant.
  ///
  /// In en, this message translates to:
  /// **'Remove importance'**
  String get unmarkImportant;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get remove;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get deleted;

  /// No description provided for @listDeleted.
  ///
  /// In en, this message translates to:
  /// **'List deleted'**
  String get listDeleted;

  /// No description provided for @stepDeleted.
  ///
  /// In en, this message translates to:
  /// **'Step deleted'**
  String get stepDeleted;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not undo. Check the current state of the item.'**
  String get undoFailed;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'Task or list unavailable'**
  String get notFound;

  /// No description provided for @createdOn.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get createdOn;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @discardDraft.
  ///
  /// In en, this message translates to:
  /// **'Discard this draft?'**
  String get discardDraft;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @amoled.
  ///
  /// In en, this message translates to:
  /// **'AMOLED'**
  String get amoled;

  /// No description provided for @russian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get russian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @signInYandex.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Yandex ID'**
  String get signInYandex;

  /// No description provided for @connectYandex.
  ///
  /// In en, this message translates to:
  /// **'Connect Yandex ID'**
  String get connectYandex;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About SvoiDo'**
  String get about;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyDate.
  ///
  /// In en, this message translates to:
  /// **'Updated December 18, 2026'**
  String get privacyDate;

  /// No description provided for @privacyHeading0.
  ///
  /// In en, this message translates to:
  /// **'On your device'**
  String get privacyHeading0;

  /// No description provided for @privacyBody0.
  ///
  /// In en, this message translates to:
  /// **'Tasks, steps, notes, reminders, settings, chosen backgrounds and attachments are stored on your device. No account is required. Android can show task titles in notifications and the widget. Limit visibility in Android settings or remove the widget.'**
  String get privacyBody0;

  /// No description provided for @privacyHeading1.
  ///
  /// In en, this message translates to:
  /// **'Yandex ID'**
  String get privacyHeading1;

  /// No description provided for @privacyBody1.
  ///
  /// In en, this message translates to:
  /// **'When you sign in, Yandex processes the authorization request. SvoiDo receives your account ID, name, avatar information and access token. Session details are encrypted with a key in Android Keystore. A cached avatar is available offline. Signing out removes the local session and profile cache. You can revoke access in Yandex ID.'**
  String get privacyBody1;

  /// No description provided for @privacyHeading2.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get privacyHeading2;

  /// No description provided for @privacyBody2.
  ///
  /// In en, this message translates to:
  /// **'If you enable sync, SvoiDo sends a history of changes to lists, tasks and steps to its folder on your Yandex Disk. This includes notes, due dates, reminders, deletion records, an app-specific device ID and operation numbers. Automatic sync may run in the background. Sync is not end-to-end encrypted. Yandex services are covered by the Yandex privacy policy.'**
  String get privacyBody2;

  /// No description provided for @privacyHeading3.
  ///
  /// In en, this message translates to:
  /// **'Retention and deletion'**
  String get privacyHeading3;

  /// No description provided for @privacyBody3.
  ///
  /// In en, this message translates to:
  /// **'Deleting a task does not erase its history. Signing out stops sync but keeps tasks and their account association. To remove all data, stop sync on all devices, clear SvoiDo storage in Android, then separately delete the app folder and empty its entries from Yandex Disk trash. Delete your backups and exports as well. Standard JSON and CSV files are not encrypted. Password-protected backups are encrypted on the device. The password is not saved. Imported entries are stored with your other tasks.'**
  String get privacyBody3;

  /// No description provided for @privacyHeading4.
  ///
  /// In en, this message translates to:
  /// **'Website and updates'**
  String get privacyHeading4;

  /// No description provided for @privacyBody4.
  ///
  /// In en, this message translates to:
  /// **'When you visit the site, check for updates or download an APK, GitHub infrastructure receives your IP address, request time, resource path and technical browser or app headers to deliver files and protect the service. In the website version, checks can run automatically at startup and downloads can run on unmetered networks. Task contents are not sent for these purposes. The provider sets its network log retention periods. RuStore manages updates for its version. A manual check opens the app page in RuStore. Date recognition processes task text locally.'**
  String get privacyBody4;

  /// No description provided for @privacyHeading5.
  ///
  /// In en, this message translates to:
  /// **'Author and privacy questions'**
  String get privacyHeading5;

  /// No description provided for @privacyBody5.
  ///
  /// In en, this message translates to:
  /// **'SvoiDo is by MagisterGudvin. The app and site use no advertising trackers or third-party behavioral analytics. For privacy questions, use the author’s GitHub profile @MagisterGudvin. Never include personal data, tokens, backups or task contents in public requests.'**
  String get privacyBody5;

  /// No description provided for @chooseIcon.
  ///
  /// In en, this message translates to:
  /// **'Choose an icon'**
  String get chooseIcon;

  /// No description provided for @saveTask.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get saveTask;

  /// No description provided for @saveName.
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get saveName;

  /// No description provided for @groupMenu.
  ///
  /// In en, this message translates to:
  /// **'Select group'**
  String get groupMenu;

  /// No description provided for @chooseList.
  ///
  /// In en, this message translates to:
  /// **'Select list'**
  String get chooseList;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @openTask.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get openTask;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @chooseProfile.
  ///
  /// In en, this message translates to:
  /// **'Choose a profile'**
  String get chooseProfile;

  /// No description provided for @cloudProfile.
  ///
  /// In en, this message translates to:
  /// **'Cloud profile'**
  String get cloudProfile;

  /// No description provided for @worksOffline.
  ///
  /// In en, this message translates to:
  /// **'Works offline'**
  String get worksOffline;

  /// No description provided for @noAccountNeeded.
  ///
  /// In en, this message translates to:
  /// **'No account needed'**
  String get noAccountNeeded;

  /// No description provided for @storedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Your tasks stay on this device.'**
  String get storedOnDevice;

  /// No description provided for @cloudDetails.
  ///
  /// In en, this message translates to:
  /// **'About cloud sync'**
  String get cloudDetails;

  /// No description provided for @manageLists.
  ///
  /// In en, this message translates to:
  /// **'Manage lists'**
  String get manageLists;

  /// No description provided for @finishManagingLists.
  ///
  /// In en, this message translates to:
  /// **'Finish editing lists'**
  String get finishManagingLists;

  /// No description provided for @accent.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get accent;

  /// No description provided for @background.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get background;

  /// No description provided for @cardOpacity.
  ///
  /// In en, this message translates to:
  /// **'Card opacity'**
  String get cardOpacity;

  /// No description provided for @inheritAppearance.
  ///
  /// In en, this message translates to:
  /// **'Use app appearance'**
  String get inheritAppearance;

  /// No description provided for @listAppearance.
  ///
  /// In en, this message translates to:
  /// **'List appearance'**
  String get listAppearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @lavender.
  ///
  /// In en, this message translates to:
  /// **'Lavender'**
  String get lavender;

  /// No description provided for @blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// No description provided for @mint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get mint;

  /// No description provided for @amber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get amber;

  /// No description provided for @coral.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get coral;

  /// No description provided for @orchid.
  ///
  /// In en, this message translates to:
  /// **'Orchid'**
  String get orchid;

  /// No description provided for @leaves.
  ///
  /// In en, this message translates to:
  /// **'Summer meadow'**
  String get leaves;

  /// No description provided for @stars.
  ///
  /// In en, this message translates to:
  /// **'Moonlit lake'**
  String get stars;

  /// No description provided for @contours.
  ///
  /// In en, this message translates to:
  /// **'Sunset at sea'**
  String get contours;

  /// No description provided for @mountains.
  ///
  /// In en, this message translates to:
  /// **'Snowy peaks'**
  String get mountains;

  /// No description provided for @orbits.
  ///
  /// In en, this message translates to:
  /// **'Saturn'**
  String get orbits;

  /// No description provided for @plain.
  ///
  /// In en, this message translates to:
  /// **'Solid colour'**
  String get plain;

  /// No description provided for @dayHeadingDate.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String dayHeadingDate(DateTime date);

  /// No description provided for @addStep.
  ///
  /// In en, this message translates to:
  /// **'Add a step'**
  String get addStep;

  /// No description provided for @editStep.
  ///
  /// In en, this message translates to:
  /// **'Edit step'**
  String get editStep;

  /// No description provided for @deleteList.
  ///
  /// In en, this message translates to:
  /// **'Delete list'**
  String get deleteList;

  /// No description provided for @restoreList.
  ///
  /// In en, this message translates to:
  /// **'Restore list'**
  String get restoreList;

  /// No description provided for @moveListToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move this list and its tasks to the trash?'**
  String get moveListToTrash;

  /// No description provided for @listTemplates.
  ///
  /// In en, this message translates to:
  /// **'List templates'**
  String get listTemplates;

  /// No description provided for @templateTasks.
  ///
  /// In en, this message translates to:
  /// **'One task per line'**
  String get templateTasks;

  /// No description provided for @longTask.
  ///
  /// In en, this message translates to:
  /// **'Each task can have up to 500 characters'**
  String get longTask;

  /// No description provided for @homeTemplate.
  ///
  /// In en, this message translates to:
  /// **'Home and family'**
  String get homeTemplate;

  /// No description provided for @homeTasks.
  ///
  /// In en, this message translates to:
  /// **'Plan meals for the week\nCheck household supplies\nMake a shopping list'**
  String get homeTasks;

  /// No description provided for @parentsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Parenting'**
  String get parentsTemplate;

  /// No description provided for @parentsTasks.
  ///
  /// In en, this message translates to:
  /// **'Check the child’s schedule\nPack for tomorrow\nPlan a family day out'**
  String get parentsTasks;

  /// No description provided for @fitnessTemplate.
  ///
  /// In en, this message translates to:
  /// **'Fitness and nutrition'**
  String get fitnessTemplate;

  /// No description provided for @fitnessTasks.
  ///
  /// In en, this message translates to:
  /// **'Choose workout days\nPack workout clothes\nPlan meals for the day'**
  String get fitnessTasks;

  /// No description provided for @projectTemplate.
  ///
  /// In en, this message translates to:
  /// **'Personal projects'**
  String get projectTemplate;

  /// No description provided for @projectTasks.
  ///
  /// In en, this message translates to:
  /// **'Describe the desired outcome\nChoose a small first step\nSet a time to review progress'**
  String get projectTasks;

  /// No description provided for @booksTemplate.
  ///
  /// In en, this message translates to:
  /// **'Books and learning'**
  String get booksTemplate;

  /// No description provided for @booksTasks.
  ///
  /// In en, this message translates to:
  /// **'Choose a book or course\nRead the first chapter\nWrite down one idea to try'**
  String get booksTasks;

  /// No description provided for @billsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Household bills'**
  String get billsTemplate;

  /// No description provided for @billsTasks.
  ///
  /// In en, this message translates to:
  /// **'Submit meter readings\nPay utility bills\nCheck the internet bill'**
  String get billsTasks;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return StringsEn();
    case 'ru':
      return StringsRu();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
