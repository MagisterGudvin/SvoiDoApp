import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/steps.dart';

void main() {
  test('v3 migration preserves tied list order, steps and local drafts across restart', () async {
    final dir = await Directory.systemTemp.createTemp('daily');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.db');
    final fixture = jsonDecode(
      await File('test/schema/drift_schema_v3.json').readAsString(),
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
      old.execute("""PRAGMA user_version=3;
 INSERT INTO local_identity(slot,profile_id,device_id) VALUES(1,'p','d');
 INSERT INTO list_groups(id,name) VALUES('g','Group');
 INSERT INTO task_lists(id,name,group_id) VALUES('a','A',NULL),('b','B',NULL),('c','C','g'),('d','D','g');
 INSERT INTO tasks(id,title,created_at) VALUES('t','Task',123);
 INSERT INTO task_steps(id,task_id,title) VALUES('s','t','Step');""");
    } finally {
      old.close();
    }
    WorkspaceDatabase open() =>
        WorkspaceDatabase(NativeDatabase(file, setup: configureSqlite));
    var db = open();
    var repo = LocalTasks(db);
    const draft = TaskDraft(
      title: 'Tea',
      listId: 'b',
      important: true,
      note: 'green',
      dueDay: '2027-01-01',
    );
    try {
      await repo.moveList('b', up: true);
      await repo.moveList('c', up: false);
      await repo.saveDraft('day:', draft);
      expect(
        (await db.select(db.syncOperations).get()).every(
          (e) => e.entityType == 'list',
        ),
        isTrue,
      );
    } finally {
      await db.close();
    }
    db = open();
    repo = LocalTasks(db);
    addTearDown(db.close);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect((await StepsRepository(db).watch('t').first).single.title, 'Step');
    final rows = await repo.watchLists().first;
    expect(rows.where((l) => l.groupId == null).map((l) => l.id), ['b', 'a']);
    expect(rows.where((l) => l.groupId == 'g').map((l) => l.id), ['d', 'c']);
    expect(await repo.readDraft('all:'), isNull);
    final restored = (await repo.readDraft('day:'))!;
    expect(
      (
        restored.title,
        restored.listId,
        restored.important,
        restored.note,
        restored.dueDay,
      ),
      ('Tea', 'b', true, 'green', '2027-01-01'),
    );
    await repo.setListDeleted('b', true);
    await expectLater(
      repo.submitDraft('day:', 'new', restored),
      throwsStateError,
    );
    expect(await repo.readDraft('day:'), isNotNull);
    await repo.setListDeleted('b', false);
    await repo.submitDraft('day:', 'new', restored);
    expect(await repo.readDraft('day:'), isNull);
    expect((await repo.watchTask('new').first)!.draft.note, 'green');
  });
  test('Search matches Cyrillic steps once and respects trash', () async {
    final db = WorkspaceDatabase(NativeDatabase.memory(setup: configureSqlite));
    addTearDown(db.close);
    await db.createLocalProfile();
    final repo = LocalTasks(db), steps = StepsRepository(db);
    final list = await repo.createList('List', '', null);
    await repo.createTask('t', TaskDraft(title: 'Task', listId: list));
    await steps.add('1', 't', 'Купить чай');
    await steps.add('2', 't', 'Заварить ЧАЙ');
    final stream = repo.watchTasks((
      scope: TaskScope.search,
      listId: null,
      today: '2026-12-12',
      phrase: 'чаЙ',
      limit: 20,
    ));
    expect((await stream.first).single.id, 't');
    await repo.setListDeleted(list, true);
    expect(await stream.first, isEmpty);
    await repo.setListDeleted(list, false);
    await steps.remove('1');
    expect((await stream.first).single.id, 't');
    final empty = stream
        .firstWhere((items) => items.isEmpty)
        .timeout(const Duration(seconds: 3));
    await steps.remove('2');
    expect(await empty, isEmpty);
  });
}
