import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';

void main() {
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
