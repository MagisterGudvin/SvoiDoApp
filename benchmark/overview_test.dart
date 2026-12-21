import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, Variable;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';

void main() {
  testWidgets('overview with 100 personal lists, 10000 tasks', (t) async {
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
    var maxMounted = 0;
    final firstFrames = <int>[], repeatSwitches = <int>[];
    final switches = <int>[], opens = <int>[], updates = <int>[];
    for (var i = 0; i < 8; i++) {
      final watch = Stopwatch()..start();
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      if (i > 0) opens.add(watch.elapsedMicroseconds);
      expect(find.byKey(const ValueKey('tab-0')), findsOneWidget);
      watch.reset();
      await t.tap(find.byKey(const ValueKey('tasks-more')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('manage-lists')));
      await t.pump();
      if (i > 0) firstFrames.add(watch.elapsedMicroseconds);
      await t.pumpAndSettle();
      if (i > 0) switches.add(watch.elapsedMicroseconds);
      final mounted = find.textContaining('Дом ').evaluate().length;
      expect(mounted, greaterThan(0));
      if (mounted > maxMounted) maxMounted = mounted;
      if (i == 0) stdout.writeln('Mounted lists: $mounted');
      watch.reset();
      await db.customUpdate(
        'UPDATE tasks SET note=? WHERE id=?',
        variables: [Variable('note$i'), Variable('t1')],
        updates: {db.tasks},
      );
      await t.pumpAndSettle();
      if (i > 0) updates.add(watch.elapsedMicroseconds);
      await t.tap(find.byKey(const ValueKey('tab-0')));
      await t.pumpAndSettle();
      watch.reset();
      await t.tap(find.byKey(const ValueKey('tasks-more')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('manage-lists')));
      await t.pumpAndSettle();
      if (i > 0) repeatSwitches.add(watch.elapsedMicroseconds);
      if (i == 7) {
        await t.fling(
          find.byType(Scrollable).first,
          const Offset(0, -8500),
          3000,
        );
        await t.pumpAndSettle();
        expect(find.text('Дом 99'), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
    }
    opens.sort();
    switches.sort();
    firstFrames.sort();
    repeatSwitches.sort();
    updates.sort();
    stdout.writeln(
      'BENCH overview us firstFrame=${firstFrames[3]} tab=${switches[3]} repeat=${repeatSwitches[3]} median=${opens[3]} note=${updates[3]} rssMiB=${ProcessInfo.currentRss ~/ 1048576}',
    );
    await db.close();
    expect(maxMounted, lessThan(40));
  });
}
