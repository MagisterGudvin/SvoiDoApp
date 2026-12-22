import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:svoido/core/storage/database.dart';

Future<void> checkPlans(WorkspaceDatabase db) async {
  Future<String> plan(String sql) async =>
      (await db.customSelect('EXPLAIN QUERY PLAN $sql').get())
          .map((r) => r.read<String>('detail'))
          .join(' ');
  for (final (filter, index) in [
    ('1', 'tasks_by_page'),
    ("my_day='2026-12-13'", 'tasks_by_day_page'),
    ('due_day IS NOT NULL', 'tasks_by_plan_page'),
    ('important', 'important_tasks_by_page'),
    ("list_id='id'", 'tasks_by_overview'),
  ]) {
    final details = await plan("""
      SELECT t.* FROM tasks t WHERE deleted=0 AND $filter AND NOT paused_copy
      AND (list_id IS NULL OR EXISTS (SELECT id FROM task_lists WHERE id=t.list_id AND NOT deleted))
      ORDER BY completed, created_at DESC, position, id LIMIT 81""");
    expect(details, contains(index), reason: filter);
    expect(details, isNot(contains('TEMP B-TREE')));
  }
  expect(
    await plan(
      "SELECT * FROM tasks WHERE reminder IS NOT NULL AND NOT deleted AND NOT completed",
    ),
    contains('tasks_with_reminder'),
  );
  expect(
    await plan(
      "SELECT * FROM sync_operations WHERE entity_type='task' AND entity_id='t'",
    ),
    contains('operations_by_entity'),
  );
}

void main() {
  test('Fresh workspace uses the same indexes as upgraded databases', () async {
    final db = WorkspaceDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await checkPlans(db);
  });
  for (final version in [8, 9, 10, 11, 12]) {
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
        INSERT INTO tasks(id,title,created_at,my_day,due_day,important)
          VALUES('t','Before',1,'2026-12-13','2026-12-13',1);
        INSERT INTO sync_operations(device_id,seq,clock,entity_type,entity_id,fields)
          VALUES('remote',1,1,'task','t','{"title":"Before"}');''');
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
            expect(
              (await db.select(db.syncOperations).getSingle()).entityId,
              't',
            );
            await checkPlans(db);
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
