import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/steps.dart';

void main() {
  test(
    'Upgrade a v2 task, edit steps, restore its parent and reopen the database',
    () async {
      final dir = await Directory.systemTemp.createTemp('svoido-steps');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/test.db');
      final fixture = jsonDecode(
        await File('test/schema/drift_schema_v2.json').readAsString(),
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
        old.execute(
          """PRAGMA user_version=2;
      INSERT INTO local_identity(slot,profile_id,device_id) VALUES(1,'p','d');
      INSERT INTO tasks(id,title,created_at) VALUES('t','Before upgrade',123);
      INSERT INTO appearance_settings(scope,accent,pattern,opacity) VALUES('app',2,3,88);""",
        );
      } finally {
        old.close();
      }
      final db = WorkspaceDatabase(NativeDatabase(file));
      final repo = StepsRepository(db);
      try {
        expect((await db.select(db.appearanceSettings).getSingle()).pattern, 3);
        await repo.add('a', 't', ' First ');
        await repo.add('a', 't', ' First ');
        await repo.add('b', 't', 'Second');
        expect((await repo.watch('t').first).map((s) => s.title), [
          'First',
          'Second',
        ]);
        await repo.rename('a', 'Changed');
        await repo.complete('a', true);
        await repo.remove('b');
        final before = (await db.select(db.syncOperations).get()).length;
        expect(before, 5);
        await expectLater(
          repo.add('invalid', 'absent', 'Bad parent'),
          throwsA(isA<SqliteException>()),
        );
        expect((await db.select(db.syncOperations).get()).length, before);
        await LocalTasks(db).setDeleted('t', true);
        await LocalTasks(db).setDeleted('t', false);
      } finally {
        await db.close();
      }
      final again = WorkspaceDatabase(NativeDatabase(file));
      addTearDown(again.close);
      final step = (await StepsRepository(again).watch('t').first).single;
      expect((step.title, step.completed), ('Changed', true));
      expect(
        (await again.select(again.tasks).getSingle()).title,
        'Before upgrade',
      );
      expect(
        await again.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );
}
