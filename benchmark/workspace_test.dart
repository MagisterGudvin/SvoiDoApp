import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  test('first page, search and insert in 100 lists', () async {
    for (final n in [10, 100, 1000, 10000]) {
      final db = WorkspaceDatabase(
        NativeDatabase.memory(setup: configureSqlite),
      );
      await db.createLocalProfile();
      final repo = LocalTasks(db);
      await db.customStatement("""WITH RECURSIVE seq(i) AS (VALUES(0) UNION ALL SELECT i+1 FROM seq WHERE i<99)
 INSERT INTO task_lists(id,name) SELECT 'l'||i,'Дом '||i FROM seq""");
      await db.customStatement(
        """WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<$n)
 INSERT INTO tasks(id,list_id,title,note,created_at) SELECT 't'||i,'l'||(i%100),'Задача '||i,CASE WHEN i%10=0 THEN 'СРОЧНО Team' ELSE '' END,i FROM seq""",
      );
      Future<String> measure(Future<void> Function(int) run) async {
        final samples = <int>[];
        for (var i = 0; i < 24; i++) {
          await Future<void>.delayed(Duration.zero);
          final timer = Stopwatch()..start();
          await run(i);
          if (i >= 3) samples.add(timer.elapsedMicroseconds);
        }
        samples.sort();
        // 21 warm samples, nearest-rank p95. Report milliseconds.
        String ms(int index) => (samples[index] / 1000).toStringAsFixed(3);
        return '${ms(10)}/${ms(19)}';
      }

      Future<String> read(
        TaskScope scope,
        int expected, {
        String phrase = 'срочно',
        String? id,
      }) => measure((_) async {
        final rows = await repo.watchTasks((
          scope: scope,
          listId: id,
          today: '2026-12-13',
          phrase: phrase,
          limit: 80,
        )).first;
        expect(rows.length, expected.clamp(0, 80));
      });
      final all = await read(TaskScope.all, n);
      final search = await read(TaskScope.search, n ~/ 10);
      final latin = await read(TaskScope.search, n ~/ 10, phrase: 'team');
      final latinMiss = await read(TaskScope.search, 0, phrase: 'no such task');
      final list = await read(TaskScope.list, n ~/ 100, id: 'l0');
      final miss = await read(TaskScope.search, 0, phrase: 'нет такой задачи');
      final alarms = await measure((_) async {
        expect(await repo.watchReminders().first, isEmpty);
      });
      final counts = await measure((_) async {
        expect((await repo.watchCounts('2026-12-13').first)['all'], n);
      });
      final add = await measure(
        (i) => repo.createTask('a$i', const TaskDraft(title: 'Купить хлеб')),
      );
      for (var i = 0; i < 24; i++) {
        await repo.createTask('b$i', const TaskDraft(title: 'Купить хлеб'));
      }
      final legacyRoundTrip = await measure((i) async {
        await repo.setDeleted('a$i', true);
        await repo.setDeleted('a$i', false);
      });
      final guardedRoundTrip = await measure((i) async {
        final undo = await repo.trashTasks({'b$i'});
        await undo();
      });
      stdout.writeln(
        'UNDO tasks=$n direct=$legacyRoundTrip guarded=$guardedRoundTrip',
      );
      stdout.writeln(
        'BENCH tasks=$n all=$all search=$search latin=$latin latinMiss=$latinMiss miss=$miss list=$list alarms=$alarms counts=$counts create=$add rssMiB=${ProcessInfo.currentRss ~/ 1048576}',
      );
      await db.close();
    }
  });

  test('Bulk changes keep 1000 reminders and long notes consistent', () async {
    final db = WorkspaceDatabase(NativeDatabase.memory(setup: configureSqlite));
    addTearDown(db.close);
    await db.createLocalProfile();
    final repo = LocalTasks(db);
    await db.customStatement("""
      WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<10000)
      INSERT INTO tasks(id,title,note,created_at,completed,reminder)
      SELECT 't'||i, printf('%0490d',i), printf('%01024d',i), i, i>5000,
        CASE WHEN i%5=0 THEN '2030-01-20T09:30' END FROM seq
    """);
    Future<void> check(int count) async {
      final alarms = await repo.watchAlarmSchedule().first;
      expect(alarms, hasLength(count));
      expect(alarms.map((a) => a.id).toSet(), hasLength(count));
    }

    await check(1000);
    final ids = {for (var i = 1; i <= 500; i++) 't${i * 5}'};
    await repo.applyTasks(ids, TaskAction.complete);
    await check(500);
    await repo.applyTasks(ids, TaskAction.reopen);
    await check(1000);
    final undo = await repo.trashTasks(ids);
    await check(500);
    await undo();
    await check(1000);
    final page = await repo
        .watchTasks(
          (
            scope: TaskScope.all,
            listId: null,
            today: '2030-01-20',
            phrase: '',
            limit: 80,
          ),
          sort: TaskSort.title,
          includeNotes: false,
        )
        .first;
    expect(page.first.id, 't1');
    expect(page.last.id, 't80');
    expect(page.every((t) => t.draft.note.isEmpty), isTrue);
    expect((await repo.watchTask('t5').first)!.draft.note, hasLength(1024));
  });
}
