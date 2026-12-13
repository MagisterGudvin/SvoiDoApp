import 'package:svoido/features/synchronization/recovery.dart';

import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/task.dart';

class FakeDisk implements JournalDisk {
  final files = <String, String>{};
  bool interrupt = false;
  @override
  Future<List<String>> list() async => [
    ...files.keys.toList().reversed,
    ...files.keys,
  ];
  @override
  Future<String> read(String file) async => files[file]!;
  @override
  Future<void> put(String file, String data) async {
    if (files.containsKey(file)) expect(files[file], data);
    files[file] = data;
    if (interrupt) throw const SocketException('offline');
  }
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDownAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);
  late WorkspaceDatabase a, b;
  late FakeDisk disk;
  late DiskSync left, right;
  late LocalTasks x, y;
  setUp(() async {
    a = WorkspaceDatabase(NativeDatabase.memory());
    b = WorkspaceDatabase(NativeDatabase.memory());
    await a.createLocalProfile();
    await b.createLocalProfile();
    disk = FakeDisk();
    left = DiskSync(a);
    right = DiskSync(b);
    x = LocalTasks(a);
    y = LocalTasks(b);
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });
  Future<void> exchange() async {
    await left.sync('one', disk, consent: true);
    await right.sync('one', disk, consent: true);
    await left.sync('one', disk);
  }

  test('Two replicas merge fields, transfers, steps, simultaneous deletes and observed restores', () async {
    final id = await x.createList('Home', '🏠', null);
    final draft = TaskDraft(title: 'Tea', listId: id, dueDay: '2026-12-18');
    await x.createTask('t', draft);
    await StepsRepository(a).add('s', 't', 'Warm');
    await exchange();
    expect((await b.select(b.tasks).getSingle()).listId, id);
    await x.editTask('t', draft, const TaskDraft(title: 'Coffee'));
    await y.setImportant('t', true);
    await StepsRepository(b).complete('s', true);
    await exchange();
    final task = await b.select(b.tasks).getSingle();
    expect(task, await a.select(a.tasks).getSingle());
    expect(
      (task.title, task.important, task.listId, task.dueDay),
      ('Coffee', true, null, null),
    );
    expect((await a.select(a.taskSteps).getSingle()).completed, isTrue);
    await x.setDeleted('t', true);
    await y.setDeleted('t', true);
    await x.setDeleted('t', false);
    await exchange();
    expect((await a.select(a.tasks).getSingle()).deleted, isTrue);
    await x.setDeleted('t', false);
    await exchange();
    expect((await b.select(b.tasks).getSingle()).deleted, isFalse);
    expect((await right.sync('one', disk)).received, 0);
  });
  test(
    'Interrupted upload resumes, account stays pinned and profile is private',
    () async {
      await a.recordChange(
        entityType: 'profile',
        entityId: 'private',
        fields: {'name': 'private'},
        write: () async {},
      );
      await x.createTask('t', const TaskDraft(title: 'Local'));
      await expectLater(left.sync('one', disk), throwsA(isA<WrongAccount>()));
      expect(disk.files, isEmpty);
      disk.interrupt = true;
      await expectLater(
        left.sync('one', disk, consent: true),
        throwsA(isA<SocketException>()),
      );
      expect(disk.files.values.single, isNot(contains('private')));
      expect((await left.preview('one')).pending, 2);
      await expectLater(
        left.sync('two', disk, consent: true),
        throwsA(isA<WrongAccount>()),
      );
      disk.interrupt = false;
      await exchange();
      expect(disk.files.length, 1);
      expect((await b.select(b.tasks).getSingle()).title, 'Local');
      expect((await left.preview('one')).pending, 0);
    },
  );
  test(
    'Gap or corrupt bytes roll back first link and all incoming rows',
    () async {
      await x.createTask('t', const TaskDraft(title: 'A'));
      await left.sync('one', disk, consent: true);
      final file = disk.files.keys.first;
      await x.setImportant('t', true);
      await left.sync('one', disk);
      final bytes = disk.files.remove(file)!;
      await expectLater(left.sync("one", disk), throwsFormatException);
      for (final version in [null, '$bytes!']) {
        if (version != null) disk.files[file] = version;
        await expectLater(
          right.sync('one', disk, consent: true),
          throwsFormatException,
        );
        expect(await b.select(b.syncOperations).get(), isEmpty);
        expect(await b.select(b.diskLink).get(), isEmpty);
      }
      disk.files[file] = bytes;
      await exchange();
      expect((await b.select(b.tasks).getSingle()).important, isTrue);
    },
  );
  test('v6 upgrade, restart and resume after interrupted upload', () async {
    final dir = await Directory.systemTemp.createTemp('sync-v6');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/tasks.db');
    final fixture = jsonDecode(
      await File('test/schema/drift_schema_v6.json').readAsString(),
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
        """PRAGMA user_version=6;
        INSERT INTO local_identity(slot,profile_id,device_id,next_seq,logical_clock) VALUES(1,'p','12345678-1234-4321-a123-123456789abc',2,1);
        INSERT INTO tasks(id,title,created_at) VALUES('old','Before',12);
        INSERT INTO sync_operations(device_id,seq,clock,entity_type,entity_id,fields)
        VALUES('12345678-1234-4321-a123-123456789abc',1,1,'task','old','{"title":"Before","createdAt":12}');""",
      );
    } finally {
      old.close();
    }
    var db = WorkspaceDatabase(NativeDatabase(file));
    disk.interrupt = true;
    try {
      await expectLater(
        DiskSync(db).sync('one', disk, consent: true),
        throwsA(isA<SocketException>()),
      );
      expect(
        (await db.select(db.diskLink).getSingle()).backup,
        contains('Before'),
      );
    } finally {
      await db.close();
    }
    db = WorkspaceDatabase(NativeDatabase(file));
    try {
      disk.interrupt = false;
      await DiskSync(db).sync('one', disk);
      await right.sync('one', disk, consent: true);
      expect((await b.select(b.tasks).getSingle()).title, 'Before');
      expect(disk.files.length, 1);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    } finally {
      await db.close();
    }
  });
  test('Simultaneous repeat completion produces a single successor', () async {
    await x.createTask(
      'series',
      const TaskDraft(
        title: 'Water',
        recurrence: 'daily',
        dueDay: '2026-12-13',
      ),
    );
    await exchange();
    await x.setCompleted('series', true);
    await y.setCompleted('series', true);
    await exchange();
    for (final db in [a, b]) {
      final tasks = await db.select(db.tasks).get();
      expect(tasks.length, 2);
      expect(tasks.where((t) => !t.completed).length, 1);
    }
  });
  test(
    'Recover once as copies, preserve newer edits and replicate the copies',
    () async {
      final recovery = LocalRecovery(a);
      expect(await recovery.preview(), isNull);
      final list = await x.createList('Work', '💼', null);
      final draft = TaskDraft(
        title: 'Old',
        note: 'note',
        listId: list,
        important: true,
        dueDay: '2026-12-31',
        reminder: '2026-12-30T12:00',
        recurrence: 'daily',
      );
      await x.createTask('old', draft);
      await x.createTask('trash', const TaskDraft(title: 'Discard'));
      await x.setDeleted('trash', true);
      await x.createTask('inbox', const TaskDraft(title: 'Inbox'));
      await x.setCompleted('inbox', true);
      await StepsRepository(a).add('s', 'old', 'read');
      await StepsRepository(a).complete('s', true);
      await exchange();
      await x.editTask('old', draft, const TaskDraft(title: 'New'));
      final plan = (await recovery.preview())!;
      expect(plan.tasks.length, 2);
      expect(plan.steps.length, 1);
      final before = (await a.select(a.syncOperations).get()).length;
      await expectLater(
        recovery.restore(plan, 'Recovered', ''),
        throwsFormatException,
      );
      expect(await a.select(a.listGroups).get(), isEmpty);
      expect((await a.select(a.syncOperations).get()).length, before);
      await recovery.restore(plan, 'Recovered', 'Inbox');
      expect((await recovery.preview())!.restored, isTrue);
      await expectLater(
        recovery.restore(plan, 'Recovered', 'Inbox'),
        throwsStateError,
      );
      await exchange();
      for (final db in [a, b]) {
        final tasks = await db.select(db.tasks).get();
        expect(tasks.length, 5);
        expect(tasks.singleWhere((t) => t.id == 'old').title, 'New');
        final copy = tasks.singleWhere((t) => t.title == 'Old');
        expect(copy.listId, isNot(list));
        expect(copy.important, isTrue);
        expect(copy.dueDay, draft.dueDay);
        expect(copy.reminder, isNull);
        expect(copy.recurrence, isNull);
        expect(tasks.where((t) => t.completed).length, 2);
        expect(
          (await db.select(db.taskSteps).get())
              .singleWhere((s) => s.taskId == copy.id)
              .completed,
          isTrue,
        );
        expect(
          await db.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      }
    },
  );
}
