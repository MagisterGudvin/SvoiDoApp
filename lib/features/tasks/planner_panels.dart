import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

Future<Map<String, Object>> panelSnapshot(
  WorkspaceDatabase db,
  Strings s,
  DateTime now,
  Map<String, String> configs,
) async {
  final result = <String, Object>{};
  final dates = [
    for (var i = 0; i < 7; i++) DateTime(now.year, now.month, now.day + i),
  ];
  final days = s.localeName == 'ru'
      ? const ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс']
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  for (final entry in configs.entries) {
    final cfg = jsonDecode(entry.value) as Map;
    final hidden = cfg['hidden'] == true;
    final rows = <Map<String, String>>[];
    String title, path;
    if (cfg['kind'] == 'week') {
      title = s.weekPanel;
      path = 'view/planned';
      final counts = await db
          .customSelect(
            '''
        SELECT t.due_day AS day, count(*) AS amount,
        min(CASE WHEN substr(t.reminder,1,10)=t.due_day THEN substr(t.reminder,12,5) END) AS first_time
        FROM tasks t LEFT JOIN task_lists l ON l.id=t.list_id
        WHERE NOT t.deleted AND NOT t.paused_copy AND NOT t.completed AND coalesce(l.deleted,0)=0
        AND t.due_day BETWEEN ? AND ? GROUP BY t.due_day
      ''',
            variables: [
              Variable.withString(calendarDay(dates.first)),
              Variable.withString(calendarDay(dates.last)),
            ],
          )
          .get();
      for (final d in dates) {
        final key = calendarDay(d);
        final data = counts
            .where((row) => row.read<String>('day') == key)
            .firstOrNull;
        final n = data?.read<int>('amount') ?? 0;
        final time = hidden ? null : data?.readNullable<String>('first_time');
        rows.add({
          'text':
              '${days[d.weekday - 1]} ${d.day}.${key.substring(5, 7)}   ·   $n${time == null ? '' : '   ·   $time'}',
          'accent': n > 0 ? '1' : '0',
          'short': '${d.day} · $n',
        });
      }
    } else if (cfg['kind'] == 'list') {
      final list = (cfg['list'] as String?) ?? '';
      final name = list.isEmpty
          ? s.inbox
          : (await (db.select(db.taskLists)
                      ..where((l) => l.id.equals(list) & l.deleted.not()))
                    .getSingleOrNull())
                ?.name;
      title = hidden ? s.list : name ?? s.listDeleted;
      path = name == null
          ? 'panel/${entry.key}'
          : list.isEmpty
          ? 'view/inbox'
          : 'list/$list';
      if (name != null) {
        final filter = list.isEmpty ? 'list_id IS NULL' : 'list_id = ?';
        final done = cfg['done'] == true ? '' : ' AND NOT completed';
        final query = hidden
            ? 'count(*) AS amount'
            : 'id, title, important, completed';
        final limit = hidden
            ? ''
            : 'ORDER BY completed, created_at DESC, position, id LIMIT 7';
        final tasks = await db
            .customSelect(
              'SELECT $query FROM tasks WHERE $filter AND NOT deleted AND NOT paused_copy $done $limit',
              variables: [if (list.isNotEmpty) Variable.withString(list)],
            )
            .get();
        for (final t in tasks) {
          if (hidden) {
            rows.add({'text': s.panelCount(t.read<int>('amount'))});
            continue;
          }
          final important = t.read<bool>('important');
          final mark = t.read<bool>('completed')
              ? '✓'
              : important
              ? '★'
              : '○';
          rows.add({
            'text':
                '$mark  ${String.fromCharCodes(t.read<String>('title').runes.take(120))}',
            'path': 'task/${t.read<String>('id')}',
            'accent': important ? '1' : '0',
          });
        }
      }
      if (rows.isEmpty) {
        rows.add({'text': name == null ? s.chooseList : s.noTasks});
      }
    } else {
      continue;
    }
    result[entry.key] = {
      'config': entry.value,
      'title': title,
      'path': path,
      'rows': rows,
    };
  }
  return result;
}

Future<void> publishPanels(
  WorkspaceDatabase db,
  Strings s,
  MethodChannel channel,
) async {
  final configs = await channel.invokeMapMethod<String, String>('panels') ?? {};
  if (configs.isEmpty) return;
  final data = await db.transaction(
    () => panelSnapshot(db, s, DateTime.now(), configs),
  );
  if (data.isNotEmpty) await channel.invokeMethod<void>('publishPanels', data);
}
