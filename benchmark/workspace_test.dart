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
 INSERT INTO tasks(id,list_id,title,note,created_at) SELECT 't'||i,'l'||(i%100),'Задача '||i,CASE WHEN i%10=0 THEN 'СРОЧНО' ELSE '' END,i FROM seq""",
      );
      Future<String> median(Future<void> Function(int) run) async {
        final samples = <int>[];
        for (var i = 0; i < 12; i++) {
          await Future<void>.delayed(Duration.zero);
          final timer = Stopwatch()..start();
          await run(i);
          if (i >= 3) samples.add(timer.elapsedMicroseconds);
        }
        samples.sort();
        return (samples[4] / 1000).toStringAsFixed(2);
      }

      Future<String> read(
        TaskScope scope,
        int expected, {
        String phrase = 'срочно',
        String? id,
      }) => median((_) async {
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
      final list = await read(TaskScope.list, n ~/ 100, id: 'l0');
      final miss = await read(TaskScope.search, 0, phrase: 'нет такой задачи');
      final alarms = await median((_) async {
        expect(await repo.watchReminders().first, isEmpty);
      });
      final counts = await median((_) async {
        expect((await repo.watchCounts('2026-12-13').first)['all'], n);
      });
      final add = await median(
        (i) => repo.createTask('a$i', const TaskDraft(title: 'Купить хлеб')),
      );
      for (var i = 0; i < 12; i++) {
        await repo.createTask('b$i', const TaskDraft(title: 'Купить хлеб'));
      }
      final legacyRoundTrip = await median((i) async {
        await repo.setDeleted('a$i', true);
        await repo.setDeleted('a$i', false);
      });
      final guardedRoundTrip = await median((i) async {
        final undo = await repo.trashTasks({'b$i'});
        await undo();
      });
      stdout.writeln(
        'UNDO tasks=$n direct=$legacyRoundTrip guarded=$guardedRoundTrip',
      );
      stdout.writeln(
        'BENCH tasks=$n all=$all search=$search miss=$miss list=$list alarms=$alarms counts=$counts create=$add rssMiB=${ProcessInfo.currentRss ~/ 1048576}',
      );
      await db.close();
    }
  });
}
