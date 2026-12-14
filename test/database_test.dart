import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:svoido/core/storage/database.dart';

void main() {
  for (final version in [8, 9]) {
    test(
      'v$version upgrades in place and the first page no longer needs a temporary sort',
      () async {
        final dir = await Directory.systemTemp.createTemp('index');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/old.db');
        final fixture = jsonDecode(
          await File('test/schema/drift_schema_v$version.json').readAsString(),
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
          old.execute('''PRAGMA user_version=$version;
        INSERT INTO local_identity(slot,profile_id,device_id) VALUES(1,'p','d');
        INSERT INTO tasks(id,title,created_at) VALUES('t','Before',1);''');
        } finally {
          old.close();
        }
        for (var i = 0; i < 2; i++) {
          final db = WorkspaceDatabase(NativeDatabase(file));
          try {
            expect((await db.select(db.tasks).getSingle()).title, 'Before');
            expect(
              await db.customSelect('PRAGMA foreign_key_check').get(),
              isEmpty,
            );
            final plan = (await db.customSelect(
              '''EXPLAIN QUERY PLAN SELECT t.* FROM tasks t LEFT JOIN task_lists l ON l.id=t.list_id
          WHERE t.deleted=0 AND NOT t.paused_copy AND (t.list_id IS NULL OR l.deleted=0)
          ORDER BY t.completed, t.created_at DESC,t.position,t.id LIMIT 80''',
            ).get()).map((r) => r.read<String>('detail')).join(' ');
            final indexes = await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type='index' AND name IN ('tasks_with_reminder','tasks_by_overview')",
                )
                .get();
            expect(indexes, hasLength(2));
            expect(plan, contains('tasks_by_page'));
            expect(plan, isNot(contains('TEMP B-TREE')));
          } finally {
            await db.close();
          }
        }
      },
    );
  }

  test(
    'First launch is explicit and the same profile survives reopening',
    () async {
      final directory = await Directory.systemTemp.createTemp('svoido-test-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/local.sqlite');
      final original = WorkspaceDatabase(NativeDatabase(file));
      expect(await original.select(original.localIdentity).get(), isEmpty);
      final first = await original.createLocalProfile();
      final again = await original.createLocalProfile();
      expect(again.profileId, first.profileId);
      await original.close();
      final reopened = WorkspaceDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final saved = await reopened.select(reopened.localIdentity).getSingle();
      expect(saved.profileId, first.profileId);
      expect(saved.deviceId, first.deviceId);
      expect(saved.profileId, isNot(saved.deviceId));
    },
  );

  test(
    'A failed operation rolls back the entity write and device sequence',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.createLocalProfile();
      Future<void> record(String id, Map<String, Object?> fields) =>
          db.recordChange(
            entityType: 'task',
            entityId: id,
            fields: fields,
            write: () => db
                .into(db.tasks)
                .insert(
                  TasksCompanion.insert(id: id, title: 'Milk', createdAt: 1),
                ),
          );
      await record('a', {'title': 'Milk'});
      await expectLater(
        record('b', {'invalid': Object()}),
        throwsA(isA<Error>()),
      );
      await record('c', {'title': 'Milk'});
      expect((await db.select(db.tasks).get()).map((t) => t.id), ['a', 'c']);
      expect((await db.select(db.syncOperations).get()).map((o) => o.seq), [
        1,
        2,
      ]);
      expect((await db.select(db.localIdentity).getSingle()).logicalClock, 2);
      await expectLater(
        db
            .into(db.tasks)
            .insert(
              TasksCompanion.insert(
                id: 'foreign',
                title: 'Test',
                createdAt: 1,
                listId: const Value('missing'),
              ),
            ),
        throwsA(anything),
      );
    },
  );
}
