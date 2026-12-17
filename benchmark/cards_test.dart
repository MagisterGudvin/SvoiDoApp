import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  test('80 cards with long notes on a background SQLite workspace', () async {
    final dir = await Directory.systemTemp.createTemp('svoido_cards');
    addTearDown(() => dir.delete(recursive: true));
    final db = WorkspaceDatabase(
      NativeDatabase.createInBackground(
        File('${dir.path}/benchmark.sqlite'),
        setup: configureSqlite,
      ),
    );
    addTearDown(db.close);
    await db.createLocalProfile();
    final repo = LocalTasks(db);
    await db.customStatement("""
      WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<500)
      INSERT INTO tasks(id,title,note,created_at)
      SELECT 't'||i, 'Task '||i, hex(zeroblob(8192)), i FROM seq
    """);
    const query = (
      scope: TaskScope.all,
      listId: null,
      today: '2026-12-17',
      phrase: '',
      limit: 80,
    );
    final samples = {true: <int>[], false: <int>[]};
    for (var i = 0; i < 34; i++) {
      for (final full in [i.isEven, i.isOdd]) {
        await Future<void>.delayed(Duration.zero);
        final watch = Stopwatch()..start();
        final rows = await repo.watchTasks(query, includeNotes: full).first;
        watch.stop();
        expect(rows.length, 80);
        expect(rows.first.id, 't500');
        expect(rows.first.draft.note.length, full ? 16384 : 0);
        if (i >= 5) samples[full]!.add(watch.elapsedMicroseconds);
      }
    }
    for (final entry in samples.entries) {
      final values = entry.value..sort();
      stdout.writeln(
        'includeNotes=${entry.key} medianUs=${values[values.length ~/ 2]}',
      );
    }
  });
}
