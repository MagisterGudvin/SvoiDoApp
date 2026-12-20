import 'package:svoido/features/tasks/task_list.dart';

import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';

void main() {
  testWidgets('switch among 100 personal lists, 10000 tasks', (t) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    await db.customStatement(
      """WITH RECURSIVE seq(i) AS (VALUES(0) UNION ALL SELECT i+1 FROM seq WHERE i<99)
 INSERT INTO task_lists(id,name,position) SELECT 'l'||i,'Дом '||i,i FROM seq""",
    );
    await db.customStatement(
      """WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<10000)
 INSERT INTO tasks(id,list_id,title,created_at) SELECT 't'||i,'l'||(i%100),'Задача '||i,i FROM seq""",
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('99+'), findsWidgets);
    final samples = <int>[];
    for (var i = 0; i < 100; i++) {
      final id = 'l$i';
      final tab = find.byKey(ValueKey('smart-$id'));
      await t.ensureVisible(tab);
      await t.pumpAndSettle();
      await t.tap(tab);
      await t.pumpAndSettle();
      expect(t.widget<TaskListScreen>(find.byType(TaskListScreen)).listId, id);
      expect(
        find.byType(TaskListScreen, skipOffstage: false).evaluate().length,
        lessThanOrEqualTo(3),
      );
      if ((i + 1) % 20 == 0) {
        samples.add(ProcessInfo.currentRss ~/ 1048576);
        stdout.writeln('Switches ${i + 1}, flutter_tester RSS in MiB $samples');
      }
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 8)));
}
