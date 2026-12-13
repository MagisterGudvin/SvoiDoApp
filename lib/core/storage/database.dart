import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class WorkspaceDatabase extends _$WorkspaceDatabase {
  WorkspaceDatabase(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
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

  /// Commits the entity change, device counter and immutable operation together.
  Future<void> recordChange({
    required String entityType,
    required String entityId,
    required Map<String, Object?> fields,
    required Future<void> Function() write,
  }) => transaction(() async {
    final identity = await select(localIdentity).getSingle();
    await write();
    final clock = identity.logicalClock + 1;
    await into(syncOperations).insert(
      SyncOperationsCompanion.insert(
        deviceId: identity.deviceId,
        seq: identity.nextSeq,
        clock: clock,
        entityType: entityType,
        entityId: entityId,
        fields: jsonEncode(fields),
      ),
    );
    await update(localIdentity).write(
      LocalIdentityCompanion(
        nextSeq: Value(identity.nextSeq + 1),
        logicalClock: Value(clock),
      ),
    );
  });
}
