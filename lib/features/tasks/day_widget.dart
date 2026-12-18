import 'package:svoido/features/tasks/planner_panels.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

const dayChannel = MethodChannel('app.svoido.android/day');

TaskQuery dayQuery(String today) =>
    (scope: TaskScope.day, today: today, listId: null, phrase: '', limit: 6);

Map<String, Object> dayPanel(String day, Strings s, List<TaskItem> tasks) => {
  'day': day,
  'title': s.day,
  'language': s.localeName,
  'add': s.addTask,
  'empty': s.noTasks,
  'finish': s.finish,
  'important': s.important,
  'rows': [
    for (final t in tasks)
      if (!t.completed && !t.deleted && t.draft.myDay == day)
        {
          'id': t.id,
          'title': String.fromCharCodes(t.draft.title.runes.take(160)),
          'important': t.draft.important.toString(),
          if (t.draft.reminder case final String time
              when time.startsWith('${day}T') && time.length == 16)
            'time': time.substring(11),
        },
  ],
};

List<Map<String, String>> alarmRows(Strings s, List<AlarmEntry> tasks) => [
  for (final t in tasks)
    {
      'id': t.id,
      'title': t.title,
      'time': t.time,
      'label': s.reminder,
      'finish': s.finish,
      'snooze': s.snooze,
      'open': s.openTask,
    },
];

Future<Strings> workspaceStrings(String language) async {
  final code = language == 'system'
      ? WidgetsBinding.instance.platformDispatcher.locale.languageCode
      : language;
  return Strings.delegate.load(Locale(code == 'ru' ? 'ru' : 'en'));
}

Future<void> runDayWidget(WorkspaceDatabase db) async {
  var outcome = 'invalid';
  try {
    final action = await dayChannel.invokeMapMethod<String, String>('start');
    final profile = await db.select(db.localIdentity).getSingleOrNull();
    final s = await workspaceStrings(profile?.language ?? 'system');
    final today = calendarDay(DateTime.now());
    final tasks = LocalTasks(db);
    final id = action?['id'] ?? '';
    if (profile != null && id.isNotEmpty && action?['day'] == today) {
      await db.transaction(() async {
        final item = await tasks.watchTask(id).first;
        if (item != null &&
            !item.completed &&
            !item.deleted &&
            item.draft.myDay == today) {
          await tasks.setCompleted(id, true);
        }
      });
    }
    final panel = dayPanel(
      today,
      s,
      await tasks.watchTasks(dayQuery(today), includeNotes: false).first,
    );
    if (profile == null) panel['empty'] = s.widgetSetup;
    await dayChannel.invokeMethod<void>('dayPanel', panel);
    if (profile != null && id.isNotEmpty) {
      await dayChannel.invokeMethod<void>(
        'alarms',
        alarmRows(s, await tasks.watchAlarmSchedule().first),
      );
    }
    if (action?['panels'] == 'true') await publishPanels(db, s, dayChannel);
    outcome = 'ok';
  } finally {
    try {
      await db.close();
    } finally {
      await dayChannel.invokeMethod<void>('complete', outcome);
    }
  }
}
