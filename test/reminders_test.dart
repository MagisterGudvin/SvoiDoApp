import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/recurrence.dart';

void main() {
  test('Leap years and month ends retain the original anchor', () {
    var task = const TaskDraft(
      title: 'Month',
      dueDay: '2024-01-31',
      recurrence: 'monthly',
      reminder: '2024-01-30T09:15',
    );
    task = nextOccurrence(task, DateTime(2024, 1, 31));
    expect(task.dueDay, '2024-02-29');
    expect(task.reminder, '2024-02-28T09:15');
    task = nextOccurrence(task, DateTime(2024, 2, 29));
    expect(task.dueDay, '2024-03-31');
    task = const TaskDraft(
      title: 'Leap',
      dueDay: '2024-02-29',
      recurrence: 'yearly',
    );
    task = nextOccurrence(task, DateTime(2024, 3));
    expect(task.dueDay, '2025-02-28');
    expect(nextOccurrence(task, DateTime(2027, 3)).dueDay, '2028-02-29');
  });
  test(
    'Calendar intervals skip missed dates and preserve local hours across DST',
    () {
      for (final e in {
        'daily': '2026-03-09',
        'weekly': '2026-03-13',
        'days:24': '2026-03-10',
        'weekdays': '2026-03-09',
        'interval:3': '2026-03-09',
      }.entries) {
        final draft = TaskDraft(
          title: 'A',
          reminder: '2026-03-06T09:15',
          recurrence: e.key,
        );
        final next = nextOccurrence(draft, DateTime(2026, 3, 8, 22));
        expect(next.reminder, '${e.value}T09:15');
        expect(next.dueDay, isNull);
      }
    },
  );
  test('Migrate v4 without losing draft, complete once and suppress reminders on undo and trash', () async {
    final dir = await Directory.systemTemp.createTemp('reminders');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.db');
    final fixture = jsonDecode(
      await File('test/schema/drift_schema_v4.json').readAsString(),
    ) as Map;
    final old = sqlite3.open(file.path);
    try {
      for (final entry in fixture['fixed_sql'] as List) {
        old.execute(
          (entry['sql'] as List).singleWhere(
                (s) => s['dialect'] == 'sqlite',
              )['sql']
              as String,
        );
      }
      old.execute("""PRAGMA user_version=4;
 INSERT INTO local_identity(slot,profile_id,device_id) VALUES(1,'p','d');
 INSERT INTO quick_drafts(scope,title,note,important,in_my_day) VALUES('all:','Saved','',0,0);
 INSERT INTO tasks(id,title,created_at) VALUES('t','Task',123);""");
    } finally {
      old.close();
    }
    var db = WorkspaceDatabase(NativeDatabase(file));
    var repo = LocalTasks(db, clock: () => DateTime(2026, 1, 31));
    final id = await repo.createList('List', '', null);
    expect((await repo.readDraft('all:'))!.title, 'Saved');
    final draft = TaskDraft(
      title: 'Task',
      listId: id,
      recurrence: 'monthly',
      dueDay: '2026-01-31',
      reminder: '2026-01-31T12:00',
    );
    await repo.editTask('t', (await repo.watchTask('t').first)!.draft, draft);
    final steps = StepsRepository(db);
    await steps.add('step', 't', 'One');
    await steps.complete('step', true);
    await Future.wait([
      repo.setCompleted('t', true),
      repo.setCompleted('t', true),
    ]);
    final child = successorId('t');
    expect((await repo.watchReminders().first).single.id, child);
    expect((await steps.watch(child).first).single.completed, false);
    await repo.setCompleted('t', false);
    expect((await repo.watchReminders().first).single.id, 't');
    expect((await repo.watchCounts('2026-01-31').first)['all'], 1);
    await repo.setCompleted('t', true);
    expect(await db.select(db.tasks).get(), hasLength(2));
    await repo.setListDeleted(id, true);
    expect(await repo.watchReminders().first, isEmpty);
    await repo.setListDeleted(id, false);
    await db.close();
    db = WorkspaceDatabase(NativeDatabase(file));
    addTearDown(db.close);
    repo = LocalTasks(db);
    expect(
      (await repo.watchReminders().first).single.draft.reminder,
      '2026-02-28T12:00',
    );
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    await repo.setDeleted(child, true);
    expect(await repo.watchReminders().first, isEmpty);
  });
}
