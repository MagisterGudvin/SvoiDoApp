import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/focus.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/task_entry.dart';

void main() {
  test('Clock formats long sessions', () {
    expect(formatElapsed(59), '00:59');
    expect(formatElapsed(3661), '01:01:01');
    expect(formatElapsed(360001), '100:00:01');
  });
  testWidgets(
    'Widget target, explicit smart selection, paste preview and atomic save',
    (t) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      final list = await LocalTasks(db).createList('Дом', '', null);
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      final router = GoRouter.of(t.element(find.text('My Day').first));
      await openTaskEntry(router, {'kind': 'quick', 'list': list});
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();
      await t.pumpAndSettle();
      t.testTextInput.enterText('Книга завтра');
      await t.pumpAndSettle();
      expect(find.text('Книга завтра'), findsOneWidget);
      await t.tap(find.byType(FilterChip).last);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Save task'));
      await t.pumpAndSettle();
      final row = await db.select(db.tasks).getSingle();
      expect(row.title, 'Книга');
      expect(row.listId, list);
      expect(row.dueDay, isNotNull);
      t.testTextInput.enterText('- Вода\n- Хлеб');
      await t.pumpAndSettle();
      expect(find.text('Paste a list'), findsOneWidget);
      expect(await db.select(db.tasks).get(), hasLength(1));
      await t.tap(find.text('Create tasks (2)'));
      await t.pumpAndSettle();
      final tasks = await db.select(db.tasks).get();
      expect(
        tasks.map((r) => r.title),
        unorderedEquals(['Книга', 'Вода', 'Хлеб']),
      );
      expect(tasks.every((r) => r.listId == list), isTrue);
      await t.pump(const Duration(seconds: 8));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await db.close();
    },
  );
  testWidgets('Focus opens the task and reflects native paused state', (
    t,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    await LocalTasks(db)
        .createTask('id', const TaskDraft(title: 'Read', note: 'Chapter one'));
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      focusChannel,
      (MethodCall call) async => {
        'id': 'id',
        'elapsed': 60000,
        'length': 1500000,
        'running': false,
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(focusChannel, null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('My Day').first)).push('/focus/id');
    await t.pumpAndSettle();
    expect(find.text('24:00'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Chapter one'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    await db.close();
  });
}
