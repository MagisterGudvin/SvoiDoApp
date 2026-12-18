import 'package:svoido/features/settings/data_summary.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/paste.dart';

void main() {
  late WorkspaceDatabase db;
  late LocalTasks repo;
  setUp(() async {
    db = WorkspaceDatabase(NativeDatabase.memory(setup: configureSqlite));
    await db.createLocalProfile();
    repo = LocalTasks(db);
  });
  tearDown(() => db.close());
  test('Numbered lines, bullets, checkboxes and emoji', () {
    expect(pasteLines('  1. Хлеб 🍞\r\n- [x] Tea\n  \n• Вода\n3)  42'), [
      'Хлеб 🍞',
      'Tea',
      'Вода',
      '42',
    ]);
  });
  test(
    'Batch rolls back both rows and journal on a bad title or step',
    () async {
      const first = TaskDraft(title: 'Книга');
      await expectLater(
        repo.createBatch([first, const TaskDraft(title: ' ')], []),
        throwsFormatException,
      );
      await expectLater(
        repo.createBatch([first], ['ok', '']),
        throwsFormatException,
      );
      expect(await db.select(db.tasks).get(), isEmpty);
      expect(await db.select(db.taskSteps).get(), isEmpty);
      expect(await db.select(db.syncOperations).get(), isEmpty);
    },
  );
  test('Undo trashes exactly one batch', () async {
    await repo.createTask('keep', const TaskDraft(title: 'Keep'));
    final undo = await repo.createBatch(const [
      TaskDraft(title: 'Хлеб'),
      TaskDraft(title: 'Молоко'),
    ], []);
    final counts = await dataSummary(db);
    expect(counts['active'], 3);
    expect(counts['bytes'], greaterThan(0));
    expect(counts['pending'], 3);
    await undo();
    final rows = await db.select(db.tasks).get();
    expect(rows.where((r) => !r.deleted).single.id, 'keep');
    expect(await db.select(db.syncOperations).get(), hasLength(5));
  });
  test('Refuse to undo an edited batch', () async {
    final undo = await repo.createBatch(
      const [TaskDraft(title: 'Заказ')],
      ['Шаг'],
    );
    final row = await db.select(db.tasks).getSingle();
    await repo.setCompleted(row.id, true);
    await expectLater(undo(), throwsA(isA<TaskConflict>()));
    expect((await db.select(db.tasks).getSingle()).deleted, isFalse);
  });
}
