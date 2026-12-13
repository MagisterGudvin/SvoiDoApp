import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/files/files.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/steps.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDownAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);
  late WorkspaceDatabase a, b;
  final payload = Uint8List.fromList([0, 1, 2, 255]);
  setUp(() async {
    a = WorkspaceDatabase(NativeDatabase.memory());
    b = WorkspaceDatabase(NativeDatabase.memory());
    await a.createLocalProfile();
    await b.createLocalProfile();
    final repo = LocalTasks(a);
    final group = await repo.createGroup('Дом');
    final list = await repo.createList('Книги', '📚', group);
    await repo.createTask(
      't',
      TaskDraft(
        title: '=1+1',
        note: 'Пример, "тест"\r\nСтрока 2',
        listId: list,
        important: true,
        dueDay: '2027-01-03',
        reminder: '2027-01-02T09:00',
        recurrence: 'weekly',
      ),
    );
    await StepsRepository(a).add('s', 't', 'Шаг');
    await StepsRepository(a).complete('s', true);
    await TaskFiles(a).add('t', 'файл.pdf', 'application/pdf', payload);
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });
  test('Long emoji step survives backup and restore', () async {
    final text = '🌙' * 500;
    await StepsRepository(a).rename('s', text);
    final backup = await DataTransfer(a).export(csv: false);
    final target = DataTransfer(b);
    await target.apply(await target.preview(backup));
    expect((await b.select(b.taskSteps).getSingle()).title, text);
  });
  for (final csv in [false, true]) {
    test(
      'Transfer via ${csv ? 'CSV' : 'JSON'} preserves references, rejects repeats',
      () async {
        final bytes = await DataTransfer(a).export(csv: csv);
        if (csv) expect(utf8.decode(bytes), contains("'=1+1"));
        expect(utf8.decode(bytes), isNot(contains('profile_id')));
        final transfer = DataTransfer(b);
        final plan = await transfer.preview(bytes);
        expect(plan.count, csv ? 4 : 5);
        expect(await b.select(b.tasks).get(), isEmpty);
        await transfer.apply(plan);
        expect(await b.select(b.tasks).get(), await a.select(a.tasks).get());
        expect(
          await b.select(b.taskLists).get(),
          await a.select(a.taskLists).get(),
        );
        expect(
          await b.select(b.listGroups).get(),
          await a.select(a.listGroups).get(),
        );
        expect((await b.select(b.taskSteps).getSingle()).completed, isTrue);
        if (csv) {
          expect(await b.select(b.attachments).get(), isEmpty);
        } else {
          expect((await b.select(b.attachments).getSingle()).payload, payload);
        }
        expect((await transfer.preview(bytes)).count, 0);
        await expectLater(
          transfer.apply(plan),
          throwsA(isA<ChangedWorkspace>()),
        );
        expect((await b.select(b.syncOperations).get()).length, plan.count);
        expect(await b.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      },
    );
  }
  test(
    'Corruption and a late insert failure leave no partial import',
    () async {
      final bytes = await DataTransfer(a).export(csv: false);
      final transfer = DataTransfer(b);
      final edited = utf8.encode(
        utf8.decode(bytes).replaceFirst('файл', 'другой'),
      );
      await expectLater(transfer.preview(edited), throwsFormatException);
      final plan = await transfer.preview(bytes);
      await b.customStatement(
        "CREATE TRIGGER broken BEFORE INSERT ON attachments BEGIN SELECT RAISE(ABORT,'no space'); END",
      );
      await expectLater(transfer.apply(plan), throwsA(anything));
      expect(await b.select(b.syncOperations).get(), isEmpty);
      expect(await b.select(b.tasks).get(), isEmpty);
      expect(await b.select(b.listGroups).get(), isEmpty);
    },
  );
  test(
    'Attachment limits, unsafe name, duplicate and trash restoration',
    () async {
      final files = TaskFiles(a);
      await expectLater(
        files.add('t', 'copy.pdf', 'application/pdf', payload),
        throwsA(isA<DuplicateFile>()),
      );
      await expectLater(
        files.add('t', '../escape', 'text/plain', payload),
        throwsFormatException,
      );
      await expectLater(
        files.add('t', 'huge', 'text/plain', Uint8List(fileLimit + 1)),
        throwsA(isA<FileLimit>()),
      );
      await LocalTasks(a).setDeleted('t', true);
      await LocalTasks(a).setDeleted('t', false);
      final info = (await files.watch('t').first).single;
      expect((await files.get(info.id)).payload, payload);
      await files.remove(info.id);
      expect(await a.select(a.attachments).get(), isEmpty);
      expect((await a.select(a.tasks).getSingle()).deleted, isFalse);
    },
  );
  test('v7 to v8 preserves task and attachment on reopen', () async {
    final dir = await Directory.systemTemp.createTemp('upgrade');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.db');
    final fixture = jsonDecode(
      await File('test/schema/drift_schema_v7.json').readAsString(),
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
      old.execute("""PRAGMA user_version=7;
      INSERT INTO local_identity(slot,profile_id,device_id) VALUES(1,'p','d');
      INSERT INTO tasks(id,title,created_at) VALUES('t','Before',1);""");
    } finally {
      old.close();
    }
    var db = WorkspaceDatabase(NativeDatabase(file));
    try {
      await TaskFiles(db).add('t', 'a.png', 'image/png', payload);
    } finally {
      await db.close();
    }
    db = WorkspaceDatabase(NativeDatabase(file));
    try {
      expect((await db.select(db.tasks).getSingle()).title, 'Before');
      expect((await db.select(db.attachments).getSingle()).payload, payload);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    } finally {
      await db.close();
    }
  });
}
