import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/task.dart';

final stepsRepositoryProvider = Provider(
  (ref) => StepsRepository(ref.watch(databaseProvider)),
);
final stepsProvider = StreamProvider.autoDispose.family<List<TaskStep>, String>(
  (ref, id) => ref.watch(stepsRepositoryProvider).watch(id),
);

class StepsRepository {
  StepsRepository(this.db);
  final WorkspaceDatabase db;

  Stream<List<TaskStep>> watch(String taskId) =>
      (db.select(db.taskSteps)
            ..where((s) => s.taskId.equals(taskId) & s.deleted.not())
            ..orderBy([(s) => OrderingTerm.asc(s.position)]))
          .watch();

  Future<void> add(String id, String taskId, String title) =>
      db.transaction(() async {
        final existing = await (db.select(
          db.taskSteps,
        )..where((s) => s.id.equals(id))).getSingleOrNull();
        if (existing != null && existing.taskId == taskId) return;
        final text = checkedName(title, 500);
        await db.recordChange(
          entityType: 'step',
          entityId: id,
          fields: {'taskId': taskId, 'title': text},
          write: () => db
              .into(db.taskSteps)
              .insert(
                TaskStepsCompanion.insert(id: id, taskId: taskId, title: text),
              ),
        );
      });

  Future<void> rename(String id, String title) async {
    final text = checkedName(title, 500);
    await _update(id, {'title': text}, TaskStepsCompanion(title: Value(text)));
  }

  Future<void> complete(String id, bool done) => _update(id, {
    'completed': done,
  }, TaskStepsCompanion(completed: Value(done)));
  Future<UndoDelete> trash(String id) => db.reversibleDelete(
    'step',
    {id},
    (deleted) => deleted
        ? remove(id)
        : _update(
            id,
            {'deleted': false},
            const TaskStepsCompanion(deleted: Value(false)),
            restoring: true,
          ),
  );

  Future<void> remove(String id) => _update(id, {
    'deleted': true,
  }, const TaskStepsCompanion(deleted: Value(true)));

  Future<void> _update(
    String id,
    Map<String, Object?> fields,
    TaskStepsCompanion patch, {
    bool restoring = false,
  }) => db.recordChange(
    entityType: 'step',
    entityId: id,
    fields: fields,
    write: () async {
      final count =
          await (db.update(db.taskSteps)
                ..where((s) => s.id.equals(id) & s.deleted.equals(restoring)))
              .write(patch);
      if (count != 1) throw StateError('Step unavailable');
    },
  );
}
