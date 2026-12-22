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
import 'package:svoido/features/tasks/schedule_picker.dart';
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

  testWidgets(
    'Task timer validates, persists and starts the configured interval once',
    (t) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      await LocalTasks(db).createTask(
        'timer',
        TaskDraft(title: 'Read', note: 'Chapter one\n' * 100),
      );
      final messenger = t.binding.defaultBinaryMessenger;
      final starts = <MethodCall>[];
      messenger.setMockMethodCallHandler(reminderChannel, (call) async => true);
      messenger.setMockMethodCallHandler(focusChannel, (call) async {
        if (call.method == 'start') starts.add(call);
        return {
          'id': 'timer',
          'length': 420000,
          'elapsed': 0,
          'running': false,
        };
      });
      addTearDown(() async {
        messenger.setMockMethodCallHandler(focusChannel, null);
        messenger.setMockMethodCallHandler(reminderChannel, null);
        await t.pumpWidget(const SizedBox.shrink());
        await db.close();
      });
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      final router = GoRouter.of(t.element(find.text('My Day').first));
      router.push('/task/timer');
      await t.pumpAndSettle();
      final tile = find.byType(TaskTimerTile);
      await t.ensureVisible(tile);
      await t.pumpAndSettle();
      final toggle = find.descendant(of: tile, matching: find.byType(Switch));
      await t.tap(toggle);
      await t.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      final save = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      await t.enterText(field, '1441');
      await t.pump();
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await t.enterText(field, '7');
      await t.pump();
      await t.tap(save);
      await t.pumpAndSettle();
      expect((await db.select(db.taskTimers).getSingle()).minutes, 7);
      final start = find.text('Start task');
      await t.ensureVisible(start);
      await t.pumpAndSettle();
      await t.tap(start);
      await t.pumpAndSettle();
      expect(find.text('07:00'), findsOneWidget);
      await t.dragFrom(const Offset(250, 400), const Offset(0, -1300));
      await t.pumpAndSettle();
      await t.dragFrom(const Offset(250, 150), const Offset(0, 1800));
      await t.pumpAndSettle();
      expect(starts.single.arguments['minutes'], 7);
      expect(starts.single.arguments['id'], 'timer');
      router.pop();
      await t.pumpAndSettle();
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(await db.select(db.taskTimers).get(), isEmpty);
    },
  );
}
