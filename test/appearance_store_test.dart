import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/settings/appearance_store.dart';

void main() {
  test(
    'v1 workspace keeps its data and inherits appearance after upgrading',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'svoido-migrate-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/local.sqlite');
      final legacy = sqlite3.open(file.path);
      try {
        final fixture = jsonDecode(
          await File('test/schema/drift_schema_v1.json').readAsString(),
        ) as Map;
        for (final entity in fixture['fixed_sql'] as List) {
          final definitions = entity['sql'] as List;
          legacy.execute(
            definitions.singleWhere((s) => s['dialect'] == 'sqlite')['sql']
                as String,
          );
        }
        legacy.execute('''
        PRAGMA user_version = 1;
        INSERT INTO local_identity(slot, profile_id, device_id, theme, language, next_seq, logical_clock)
          VALUES (1, 'profile', 'phone', 'system', 'ru', 2, 1);
        INSERT INTO list_groups(id, name) VALUES ('g', 'Группа');
        INSERT INTO task_lists(id, name, group_id) VALUES ('l', 'Список', 'g');
        INSERT INTO tasks(id, list_id, title, created_at) VALUES ('t', 'l', 'Задача', 123);
        INSERT INTO sync_operations(device_id, seq, clock, entity_type, entity_id, fields)
          VALUES ('phone', 1, 1, 'task', 't', '{"title":"Задача"}');
      ''');
      } finally {
        legacy.close();
      }

      final db = WorkspaceDatabase(NativeDatabase(file));
      final store = AppearanceStore(db);
      const global = AppearanceStyle(accent: 2, pattern: 4, opacity: 76);
      const personal = AppearanceStyle(accent: 3, pattern: 1, opacity: 55);
      try {
        expect(await store.watch('l').first, const AppearanceStyle());
        expect(await db.select(db.appearanceSettings).get(), isEmpty);
        final profile = await db.createLocalProfile();
        expect(
          (profile.profileId, profile.theme, profile.language),
          ('profile', 'system', 'ru'),
        );
        expect((await db.select(db.taskLists).getSingle()).groupId, 'g');
        final task = await db.select(db.tasks).getSingle();
        expect((task.id, task.title, task.listId), ('t', 'Задача', 'l'));
        expect(
          await db.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        expect(
          (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
            'user_version',
          ),
          db.schemaVersion,
        );
        await store.set(null, global);
        expect(await store.watch('l').first, global);
        expect(await store.watchOverride('l').first, false);
        await store.set('l', personal);
        expect(await store.watch(null).first, global);
        final entries = await db.select(db.syncOperations).get();
        expect(entries.map((o) => o.seq), [1, 2, 3]);
        expect(entries.first.entityId, 't');
      } finally {
        await db.close();
      }

      final reopened = WorkspaceDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final saved = AppearanceStore(reopened);
      expect(await saved.watch('l').first, personal);
      expect(await saved.watchOverride('l').first, true);
      await saved.set(null, const AppearanceStyle(opacity: 74));
      expect(await saved.watch('l').first, personal);
      await saved.reset('l');
      expect(await saved.watchOverride('l').first, false);
      expect(await saved.watch('l').first, const AppearanceStyle(opacity: 74));
      expect(
        (await reopened.select(reopened.appearanceSettings).get()).length,
        1,
      );
    },
  );

  test('new profiles start in dark and invalid styles leave no change or operation', () async {
    final db = WorkspaceDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect((await db.createLocalProfile()).theme, 'dark');
    final store = AppearanceStore(db);
    await expectLater(
      store.set('missing', const AppearanceStyle()),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      store.set(null, const AppearanceStyle(pattern: 6)),
      throwsA(isA<SqliteException>()),
    );
    expect(await db.select(db.appearanceSettings).get(), isEmpty);
    expect(await db.select(db.syncOperations).get(), isEmpty);
    expect((await db.select(db.localIdentity).getSingle()).nextSeq, 1);
  });
}
