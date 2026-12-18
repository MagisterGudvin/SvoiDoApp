import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/files/files.dart';

void main() {
  late WorkspaceDatabase db;
  late DataTransfer repo;
  setUp(() async {
    db = WorkspaceDatabase(NativeDatabase.memory(setup: configureSqlite));
    await db.createLocalProfile();
    repo = DataTransfer(db);
  });
  tearDown(() => db.close());
  test('External CSV with RU headers, quoted lines, remapped columns and duplicate rows', () async {
    const header =
        '\ufeffДействие;Описание;Список;Срок;Напоминание;Важно;Статус;Повтор';
    const row =
        '"Купить; чай";"Зелёный\nс мятой";Дом;29.02.2028;29.02.2028 09:00;да;нет;ежемесячно';
    final table = CsvTable.decode(
      utf8.encode('$header\r\n$row\r\n$row\r\nПропуск;;;;;;;'),
    );
    final mapping = table.guess()..[CsvField.title] = 0;
    final preview = await table.preview(repo, mapping, {0, 1});
    expect(preview.skipped, 1);
    expect(preview.number('list'), 1);
    expect(preview.number('task'), 1);
    expect(await db.select(db.tasks).get(), isEmpty);
    await repo.apply(preview);
    final task = await db.select(db.tasks).getSingle();
    expect(task.title, 'Купить; чай');
    expect(task.note, 'Зелёный\nс мятой');
    expect(task.important, isTrue);
    expect(task.completed, isFalse);
    expect(task.dueDay, '2028-02-29');
    expect(task.reminder, '2028-02-29T09:00');
    expect(task.recurrence, 'monthly');
    expect((await table.preview(repo, mapping, {0, 1})).count, 0);
    expect(await db.select(db.syncOperations).get(), hasLength(2));
  });
  test('Tab-separated and comma-separated input with escaped quotes', () {
    for (final sep in [',', '\t']) {
      final t = CsvTable.decode(
        utf8.encode('Title${sep}Note\n"Hello ""A"""${sep}test'),
      );
      expect(t.rows.single, ['Hello "A"', 'test']);
    }
  });
  test('Reject broken records and invalid dates without writes', () async {
    for (final source in [
      'Title,Note\nno note',
      'Title\n"open',
      'Title\n\u0000',
    ]) {
      expect(() => CsvTable.decode(utf8.encode(source)), throwsFormatException);
    }
    final bad = CsvTable.decode(utf8.encode('Title,Due\nTest,2028-02-31'));
    await expectLater(bad.preview(repo, bad.guess(), {0}), throwsA(anything));
    expect(await db.select(db.tasks).get(), isEmpty);
    expect(await db.select(db.syncOperations).get(), isEmpty);
  });
}
