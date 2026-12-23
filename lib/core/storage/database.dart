import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

class JournalSizeError implements Exception {}

typedef TaskChange = ({
  String id,
  TasksCompanion values,
  Map<String, Object?> fields,
});

@DriftDatabase(include: {'schema.drift'})
class WorkspaceDatabase extends _$WorkspaceDatabase {
  WorkspaceDatabase(super.executor);

  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 13) await migrator.createTable(taskTimers);
      if (from < 12) {
        await transaction(() async {
          await migrator.createTable(taskEstimates);
          await migrator.createTable(localCompletions);
          await migrator.createIndex(completionsByDay);
        });
      }
      if (from < 9) await migrator.createIndex(tasksByPage);
      if (from < 8) await migrator.createTable(attachments);
      if (from < 7) await migrator.createTable(diskLink);
      if (from >= 2 && from < 6) {
        await migrator.alterTable(
          TableMigration(
            appearanceSettings,
            newColumns: [appearanceSettings.visual],
          ),
        );
      }
      if (from < 5) {
        await migrator.addColumn(tasks, tasks.reminder);
        await migrator.addColumn(tasks, tasks.recurrence);
        await migrator.addColumn(tasks, tasks.pausedCopy);
        if (from >= 4) {
          await migrator.addColumn(quickDrafts, quickDrafts.reminder);
          await migrator.addColumn(quickDrafts, quickDrafts.recurrence);
        }
      }
      if (from < 4) await migrator.createTable(quickDrafts);
      if (from < 2) await migrator.createTable(appearanceSettings);
      if (from < 3) {
        await migrator.createTable(taskSteps);
        await migrator.createIndex(stepsByTask);
      }
      if (from < 10) {
        await migrator.createIndex(tasksByOverview);
        await migrator.createIndex(tasksWithReminder);
      }
      if (from < 11) {
        await transaction(() async {
          await customStatement('DROP INDEX IF EXISTS tasks_by_day');
          await customStatement('DROP INDEX IF EXISTS tasks_by_due');
          await migrator.createIndex(tasksByDayPage);
          await migrator.createIndex(tasksByPlanPage);
          await migrator.createIndex(importantTasksByPage);
          await migrator.createIndex(operationsByEntity);
        });
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<LocalIdentityData> createLocalProfile() => transaction(() async {
    final current = await select(localIdentity).getSingleOrNull();
    if (current != null) return current;
    final id = const Uuid();
    return into(localIdentity).insertReturning(
      LocalIdentityCompanion.insert(
        slot: const Value(1),
        profileId: id.v4(),
        deviceId: id.v4(),
        theme: const Value('dark'),
      ),
    );
  });

  /// A short-lived undo handle. The journal is append-only, including remote
  /// changes. Check insertion order here, not a remote device's logical clock.
  Future<Future<void> Function()> reversibleDelete(
    String type,
    Set<String> ids,
    Future<void> Function(bool deleted) change,
  ) => reversibleFlag(type, ids, 'deleted', change);

  Future<Future<void> Function()> reversibleFlag(
    String type,
    Set<String> ids,
    String field,
    Future<void> Function(bool value) change,
  ) => transaction(() async {
    await change(true);
    final cursor = (await customSelect(
      'SELECT max(rowid) AS last_op FROM sync_operations',
    ).getSingle()).read<int>('last_op');
    return () => transaction(() async {
      final newer = await customSelect(
        'SELECT entity_id, fields FROM sync_operations WHERE rowid > ? AND entity_type = ?',
        variables: [Variable(cursor), Variable(type)],
      ).get();
      for (final row in newer) {
        if (!ids.contains(row.read<String>('entity_id'))) continue;
        final fields = jsonDecode(row.read<String>('fields'));
        if (fields[field] != null || fields['deleted'] != null) {
          throw StateError(
            field == 'deleted' ? 'superseded_delete' : 'superseded_completion',
          );
        }
      }
      await change(false);
    });
  });

  Future<LocalIdentityData> _reserve(int count) async =>
      (await update(localIdentity).writeReturning(
        LocalIdentityCompanion.custom(
          nextSeq: localIdentity.nextSeq + Variable(count),
          logicalClock: localIdentity.logicalClock + Variable(count),
        ),
      )).single;

  // Callers validate visibility and existence inside the same transaction.
  // One reservation and one prepared batch per chunk, still one op per task.
  Future<void> recordTaskChanges(List<TaskChange> changes) =>
      transaction(() async {
        if (changes.isEmpty) return;
        for (var start = 0; start < changes.length; start += 256) {
          final chunk = changes.skip(start).take(256).toList(growable: false);
          final restoring = [
            for (final c in chunk)
              if (c.fields['deleted'] == false) c.id,
          ];
          final observed = <String, List<List<Object>>>{};
          if (restoring.isNotEmpty) {
            final history =
                await (select(syncOperations)..where(
                      (op) =>
                          op.entityType.equals('task') &
                          op.entityId.isIn(restoring),
                    ))
                    .get();
            for (final op in history) {
              if (jsonDecode(op.fields)['deleted'] == true) {
                (observed[op.entityId] ??= []).add([op.deviceId, op.seq]);
              }
            }
          }
          final identity = await _reserve(chunk.length);
          await batch((batch) {
            for (final (i, change) in chunk.indexed) {
              batch.update(
                tasks,
                change.values,
                where: (t) => t.id.equals(change.id),
              );
              final fields = change.fields;
              batch.insert(
                syncOperations,
                SyncOperationsCompanion.insert(
                  deviceId: identity.deviceId,
                  seq: identity.nextSeq - chunk.length + i,
                  clock: identity.logicalClock - chunk.length + i + 1,
                  entityType: 'task',
                  entityId: change.id,
                  fields: jsonEncode(
                    fields['deleted'] == false
                        ? {...fields, 'observed': observed[change.id] ?? []}
                        : fields,
                  ),
                ),
              );
            }
          });
        }
      });

  /// Commits the entity change, device counter and immutable operation together.
  Future<void> recordChange({
    required String entityType,
    required String entityId,
    required Map<String, Object?> fields,
    required Future<void> Function() write,
  }) => transaction(() async {
    // Reserve both counters in the same transaction as the entity and journal.
    final identity = await _reserve(1);
    // A restore clears only deletes this replica has actually observed.
    if (fields['deleted'] == false) {
      final history =
          await (select(syncOperations)..where(
                (row) =>
                    row.entityType.equals(entityType) &
                    row.entityId.equals(entityId),
              ))
              .get();
      fields = {
        ...fields,
        'observed': [
          for (final op in history)
            if (jsonDecode(op.fields)['deleted'] == true) [op.deviceId, op.seq],
        ],
      };
    }
    // Reserve room for the operation metadata and the v1 envelope.
    final encoded = jsonEncode(fields);
    if (entityType == 'task' &&
        encoded.length > 200000 &&
        utf8.encode(jsonEncode(encoded)).length > 2097152 - 4096) {
      throw JournalSizeError();
    }
    await write();
    await into(syncOperations).insert(
      SyncOperationsCompanion.insert(
        deviceId: identity.deviceId,
        seq: identity.nextSeq - 1,
        clock: identity.logicalClock,
        entityType: entityType,
        entityId: entityId,
        fields: encoded,
      ),
    );
  });
}
