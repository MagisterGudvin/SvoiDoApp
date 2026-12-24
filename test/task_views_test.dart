import 'package:svoido/app/backdrop.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  testWidgets(
    'Loading a second page preserves scroll position and keeps rows lazy',
    (t) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      await db.customStatement(
        '''WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<120)
    INSERT INTO tasks(id,title,created_at) SELECT 't'||i,'Row '||i,i FROM seq''',
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('tasks-more')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('manage-lists')));
      await t.pumpAndSettle();
      await t.tap(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.text('Tasks'),
        ),
      );
      await t.pumpAndSettle();
      final scroll = find.byType(Scrollable).first;
      await t.scrollUntilVisible(find.text('More'), 500, scrollable: scroll);
      await t.pumpAndSettle();
      final position = t.state<ScrollableState>(scroll).position;
      final before = position.pixels;
      expect(before, greaterThan(1000));
      await t.tap(find.text('More'));
      await t.pumpAndSettle();
      expect(position.pixels, closeTo(before, 1));
      expect(find.byType(TaskCardSurface).evaluate().length, lessThan(40));
      await t.scrollUntilVisible(find.text('Row 1'), 500, scrollable: scroll);
      await t.pumpAndSettle();
      expect(find.text('Row 1'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
  testWidgets(
    'Drags never edit tasks, explicit completion, reopening and undo work',
    (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      final repo = LocalTasks(db);
      await db.createLocalProfile();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.svoido.android/accessibility'),
        (call) async => call.arguments,
      );
      await repo.createTask('id', const TaskDraft(title: 'Plan trip'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('manage-lists')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.text('Tasks'),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> swipe(double fraction) async {
        final row = find.ancestor(
          of: find.text('Plan trip'),
          matching: find.byType(TaskCardSurface),
        );
        final distance = tester.getSize(row).width * fraction;
        await tester.drag(row, Offset(distance, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
      }

      Future<void> expectUndoTimeout() async {
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Undo'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('Undo'), findsNothing);
        expect(find.text('Task deleted'), findsNothing);
      }

      Future<void> deleteFromEditor() async {
        await tester.tap(find.text('Plan trip'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      final journal = await db.select(db.syncOperations).get();
      for (final dx in [.12, .8, -.8]) {
        await swipe(dx);
        expect(await db.select(db.syncOperations).get(), journal);
        expect(find.byType(SnackBar), findsNothing);
      }
      await tester.tap(find.byTooltip('Complete'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Task completed'), findsOneWidget);
      expect((await db.select(db.tasks).getSingle()).completed, true);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await db.select(db.tasks).getSingle()).completed, false);
      await tester.tap(find.byTooltip('Complete'));
      await tester.pumpAndSettle();
      expect((await db.select(db.tasks).getSingle()).completed, true);
      await tester.tap(find.text('Completed (1)'));
      await tester.pumpAndSettle();
      await swipe(.8);
      await swipe(-.8);
      expect((await db.select(db.tasks).getSingle()).completed, true);
      await tester.tap(find.byTooltip('Reopen'));
      await tester.pumpAndSettle();
      expect((await db.select(db.tasks).getSingle()).completed, false);
      await deleteFromEditor();
      expect((await db.select(db.tasks).getSingle()).deleted, true);
      expect(
        find.ancestor(
          of: find.text('Plan trip'),
          matching: find.byType(CustomScrollView),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Plan trip'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await db.select(db.tasks).getSingle()).deleted, false);
      expect(find.text('Plan trip'), findsOneWidget);
      await deleteFromEditor();
      await expectUndoTimeout();
      expect((await db.select(db.tasks).getSingle()).deleted, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
  testWidgets('Can reopen a collapsed task and save its edited details', (
    tester,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    const day = '2026-12-03';
    final repo = LocalTasks(db);
    await db.createLocalProfile();
    await repo.createTask('id', const TaskDraft(title: 'Pack bag', myDay: day));
    await repo.setCompleted('id', true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          localClockProvider.overrideWithValue(() => DateTime.parse(day)),
        ],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('smart-view/day')));
    await tester.pumpAndSettle();
    expect(find.text('Today, Thursday, December 3'), findsOneWidget);
    expect(find.text('Pack bag'), findsNothing);
    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reopen'));
    await tester.pumpAndSettle();
    expect(find.text('Completed (1)'), findsNothing);
    await tester.tap(find.text('Pack bag'));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byKey(const ValueKey('dock-shade')), findsOneWidget);
    await tester.tap(find.text('Add a step'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Pack charger');
    await tester.pump();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect((await db.select(db.taskSteps).getSingle()).completed, true);
    await tester.tap(find.byTooltip('Mark important'));
    final note = find.byKey(const ValueKey("task-note"));
    await tester.scrollUntilVisible(
      note,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(note, "Bring charger");
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Pack bag'), findsOneWidget);
    expect(find.byTooltip('Remove importance'), findsOneWidget);
    final task = await db.select(db.tasks).getSingle();
    expect(
      (task.note, task.completed, task.important),
      ('Bring charger', false, true),
    );
    tester.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpAndSettle();
    expect(find.text('Сегодня, четверг, 3 декабря'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
}
