import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  test(
    'Active day, plan, manual order and edits with a populated journal',
    () async {
      final db = WorkspaceDatabase(
        NativeDatabase.memory(setup: configureSqlite),
      );
      addTearDown(db.close);
      await db.createLocalProfile();
      final repo = LocalTasks(db);
      const today = '2026-12-13';
      await db.customStatement("""
      WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<10000)
      INSERT INTO tasks(id,title,note,created_at,my_day,due_day)
      SELECT 't'||i, 'Задача '||i, printf('%0256d',i), i,
        CASE WHEN i%2=0 THEN '$today' END, CASE WHEN i%3=0 THEN '$today' END FROM seq
    """);
      await db.customStatement("""
      WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<20000)
      INSERT INTO sync_operations(device_id,seq,clock,entity_type,entity_id,fields)
      SELECT 'remote',i,i,'task','t'||(1+i%10000),'{"important":false}' FROM seq
    """);
      await db.customStatement('UPDATE local_identity SET logical_clock=20000');
      final ids = {for (var i = 1; i <= 80; i++) 't$i'};
      Future<void> measure(String label, Future<void> Function(int) run) async {
        final times = <int>[];
        for (var i = 0; i < 9; i++) {
          await Future<void>.delayed(Duration.zero);
          final sw = Stopwatch()..start();
          await run(i);
          if (i > 1) times.add(sw.elapsedMicroseconds);
        }
        times.sort();
        stdout.writeln('ACTION $label us=${times[3]}');
      }

      for (final scope in [
        TaskScope.day,
        TaskScope.planned,
        TaskScope.important,
      ]) {
        await measure(scope.name, (_) async {
          final rows = await repo.watchTasks((
            scope: scope,
            listId: null,
            today: today,
            phrase: '',
            limit: 81,
          )).first;
          expect(rows.length, scope == TaskScope.important ? 0 : 81);
        });
      }
      await measure('undoOne', (_) async => (await repo.trashTasks({'t1'}))());
      await measure('undo80', (_) async => (await repo.trashTasks(ids))());
      await measure(
        'complete80',
        (i) => repo.applyTasks(
          ids,
          i.isEven ? TaskAction.complete : TaskAction.reopen,
        ),
      );
      await db.customStatement(
        "INSERT INTO task_lists(id, name) VALUES('manual','Manual')",
      );
      await db.customStatement(
        "UPDATE tasks SET list_id='manual' WHERE created_at>9500",
      );
      await measure('firstMove500', (i) async {
        await db.customStatement(
          "UPDATE tasks SET position=0 WHERE list_id='manual'",
        );
        await repo.moveTask('t9999', up: true);
      });
      final moved = await db.customSelect('''
        SELECT id, position FROM tasks WHERE list_id='manual' ORDER BY position
      ''').get();
      expect(
        moved.map((r) => r.read<int>('position')),
        List.generate(500, (i) => i),
      );
      expect(moved.take(3).map((r) => r.read<String>('id')), [
        't9999',
        't10000',
        't9998',
      ]);
    },
  );
}
