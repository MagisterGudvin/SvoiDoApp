import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/recurrence.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  test('Only visible alarm fields invalidate the Android schedule', () async {
    final db = WorkspaceDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.createLocalProfile();
    final repo = LocalTasks(db);
    final list = await repo.createList('Work', '', null);
    const time = '2027-01-01T10:00';
    TaskDraft draft(String title, String note) =>
        TaskDraft(title: title, note: note, reminder: time, listId: list);
    final first = draft('Read', '');
    await repo.createTask('a', first);
    final events = <List<AlarmEntry>>[];
    final sub = repo.watchAlarmSchedule().listen(events.add);
    addTearDown(sub.cancel);
    Future<void> settle() async {
      await repo.watchAlarmSchedule().first;
      await Future<void>.delayed(Duration.zero);
    }

    await settle();
    final notes = draft('Read', 'Long private note');
    await repo.editTask('a', first, notes);
    await settle();
    expect(events, [
      [(id: 'a', title: 'Read', time: time, minutes: null)],
    ]);
    await repo.editTask('a', notes, draft('Call', notes.note));
    await settle();
    expect(events.last.single.title, 'Call');
    await db
        .into(db.taskTimers)
        .insert(const TaskTimer(taskId: 'a', minutes: 35));
    await settle();
    expect(events.last.single.minutes, 35);
    await db.delete(db.taskTimers).go();
    await settle();
    expect(events.last.single.minutes, isNull);
    await repo.setListDeleted(list, true);
    await settle();
    expect(events.last, isEmpty);
    await repo.setListDeleted(list, false);
    await settle();
    expect(events.last.single.id, 'a');
    await repo.setCompleted('a', true);
    await settle();
    expect(events.last, isEmpty);
    expect(events, hasLength(7));
  });
  test(
    'Autumn DST, changing the time, cancellation and repeated saves',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.createLocalProfile();
      final repo = LocalTasks(db, clock: () => DateTime(2026, 10, 31, 18));
      const first = TaskDraft(
        title: 'Task',
        recurrence: 'daily',
        reminder: '2026-10-31T09:00',
      );
      const changed = TaskDraft(
        title: 'Task',
        recurrence: 'daily',
        reminder: '2026-10-31T10:15',
      );
      await repo.createTask('id', first);
      await repo.editTask('id', first, changed);
      await repo.editTask('id', first, changed);
      expect(await db.select(db.syncOperations).get(), hasLength(2));
      expect(
        (await repo.watchReminders().first).single.draft.reminder,
        changed.reminder,
      );
      await repo.setCompleted('id', true);
      final next = (await repo.watchReminders().first).single;
      expect(next.draft.reminder, '2026-11-01T10:15');
      await repo.editTask(
        next.id,
        next.draft,
        TaskDraft(
          title: 'Task',
          dueDay: next.draft.dueDay,
          recurrence: 'daily',
        ),
      );
      expect(await repo.watchReminders().first, isEmpty);
      expect(await db.select(db.tasks).get(), hasLength(2));
    },
  );
  test(
    'Unrelated writes do not republish alarms or rebuild the app profile',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.createLocalProfile();
      final repo = LocalTasks(db);
      final profiles = LocalProfiles(db);
      const draft = TaskDraft(title: 'Alarm', reminder: '2027-01-01T10:00');
      await repo.createTask('a', draft);
      final alarms = <int>[];
      final names = <String>[];
      final a = repo.watchReminders().listen(
        (tasks) => alarms.add(tasks.length),
      );
      final b = profiles.watch().listen((profile) => names.add(profile!.name));
      addTearDown(a.cancel);
      addTearDown(b.cancel);
      await repo.watchReminders().first;
      await profiles.watch().first;
      for (var i = 0; i < 10; i++) {
        await repo.createTask('t$i', TaskDraft(title: 'Test $i'));
        await repo.watchReminders().first;
        await profiles.watch().first;
      }
      await repo.setCompleted('a', true);
      await profiles.rename('QA');
      await repo.watchReminders().first;
      await profiles.watch().first;
      await Future<void>.delayed(Duration.zero);

      expect(alarms, [1, 0]);
      expect(names, ['', 'QA']);
    },
  );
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
    final completion = (await repo.completeWithUndo({'t'}))!;
    expect((await repo.watchReminders().first).single.id, child);
    await completion.undo();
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
