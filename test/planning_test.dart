import 'package:svoido/features/tasks/input_settings.dart';

import 'dart:convert';

import 'package:svoido/features/tasks/workload.dart';

import 'package:svoido/features/settings/data_summary.dart';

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
  late WorkspaceDatabase db;
  late LocalTasks repo;
  setUp(() async {
    db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    repo = LocalTasks(db);
    await db.createLocalProfile();
  });
  tearDown(() => db.close());
  const day = '2026-12-12';
  Future<List<String>> ids(TaskSort sort, {int limit = 80}) async =>
      (await repo.watchTasks((
        scope: TaskScope.all,
        listId: null,
        today: day,
        phrase: '',
        limit: limit,
      ), sort: sort).first).map((t) => t.id).toList();
  test('Estimates stay local, unknown duration remains distinct, rollback is atomic', () async {
    final workload = Workload(db);
    await repo.createTask('a', const TaskDraft(title: 'A'));
    await repo.createTask('b', const TaskDraft(title: 'B'));
    final count = (await db.select(db.syncOperations).get()).length;
    await workload.save('a', 25);
    await expectLater(workload.save('b', 0), throwsRangeError);
    expect(await workload.sum({'a', 'b'}), (known: 1, minutes: 25));
    await workload.save('b', 120);
    expect(await workload.sum({'a', 'b'}), (known: 2, minutes: 145));
    await workload.save('b', null);
    expect(await workload.sum({'b'}), (known: 0, minutes: 0));
    expect((await db.select(db.syncOperations).get()).length, count);
  });
  test('Only local transitions count, cross-month week and reopens', () async {
    var now = DateTime(2026, 12, 31);
    final local = LocalTasks(db, clock: () => now);
    for (final id in ['a', 'b', 'c']) {
      await local.createTask(id, TaskDraft(title: id));
    }
    await local.setCompleted('a', true);
    now = DateTime(2027, 1, 1);
    await local.applyTasks({'b', 'c'}, TaskAction.complete);
    await local.setCompleted('a', true);
    final history = await completionHistory(db, now);
    expect(history.week, 3);
    expect(history.month, 2);
    expect(history.today, 2);
    expect(history.trend[DateTime(2026, 12, 31)], 1);
    await local.applyTasks({'a', 'b'}, TaskAction.reopen);
    expect((await completionHistory(db, now)).week, 1);
    await local.setDeleted('c', true);
    expect((await completionHistory(db, now)).week, 0);
    await expectLater(
      db.transaction(() async {
        await local.setCompleted('b', true);
        throw StateError('cancel');
      }),
      throwsStateError,
    );
    expect((await completionHistory(db, now)).week, 0);
  });
  test(
    'Statistics count visible tasks only and exclude today from overdue',
    () async {
      await repo.createTask(
        'today',
        const TaskDraft(title: 'Today', dueDay: day, note: 'one'),
      );
      await repo.createTask(
        'late',
        const TaskDraft(title: 'Late', dueDay: '2026-12-11'),
      );
      await repo.createTask(
        'copy',
        const TaskDraft(title: 'Copy', dueDay: '2026-12-10'),
      );
      await db.customStatement(
        "UPDATE tasks SET paused_copy=1 WHERE id='copy'",
      );
      await repo.createList('List', '', null, initialTasks: ['one']);
      final hidden = await repo.createList(
        'Hidden',
        '',
        null,
        initialTasks: ['two'],
      );
      await repo.setListDeleted(hidden, true);
      final counts = await dataSummary(db);
      expect(counts['active'], 3);
      expect(counts['notes'], 1);
      expect(await openByList(db, day), [
        (name: null, active: 2, late: 1),
        (name: 'List', active: 1, late: 0),
      ]);
    },
  );
  test(
    'Rank before paging, preserve due dates and exclude hidden tasks',
    () async {
      await repo.createTask(
        'later',
        const TaskDraft(title: 'Альфа', dueDay: '2026-12-13'),
      );
      await repo.createTask(
        'late',
        const TaskDraft(
          title: 'бета',
          dueDay: '2026-12-11',
          myDay: '2026-12-10',
        ),
      );
      await repo.createTask(
        'today',
        const TaskDraft(title: 'Дело', myDay: day, important: true),
      );
      await repo.createTask('open', const TaskDraft(title: 'Ящик'));
      await repo.createTask(
        'done',
        const TaskDraft(title: 'Шаг', dueDay: '2026-12-01'),
      );
      await repo.setCompleted('done', true);
      final list = await repo.createList(
        'Hidden',
        '',
        null,
        initialTasks: ['hidden'],
      );
      await repo.setListDeleted(list, true);
      expect(await ids(TaskSort.suggestions), ['late', 'later', 'open']);
      expect(await ids(TaskSort.due, limit: 2), ['late', 'later']);
      expect(await ids(TaskSort.title, limit: 2), ['later', 'late']);
      expect(await ids(TaskSort.day, limit: 1), ['today']);
      expect(await ids(TaskSort.important, limit: 1), ['today']);
      await repo.applyTasks({'late', 'later'}, TaskAction.today, today: day);
      expect(await ids(TaskSort.suggestions), ['open']);
      expect((await repo.watchTask('late').first)!.draft.dueDay, '2026-12-11');
    },
  );
  test(
    'Batch rollback includes the operation log, manual order stays in its list',
    () async {
      await repo.createTask('a', const TaskDraft(title: 'A'));
      await repo.createTask('b', const TaskDraft(title: 'B'));
      final initial = await ids(TaskSort.manual);
      await repo.moveTask(initial.last, up: true);
      expect(await ids(TaskSort.manual), initial.reversed.toList());
      final count = (await db.select(db.syncOperations).get()).length;
      await expectLater(
        repo.applyTasks({'a', 'missing'}, TaskAction.complete),
        throwsStateError,
      );
      expect((await repo.watchTask('a').first)!.completed, false);
      expect((await db.select(db.syncOperations).get()).length, count);
      for (final action in [
        TaskAction.complete,
        TaskAction.important,
        TaskAction.trash,
        TaskAction.restore,
      ]) {
        await repo.applyTasks({'a', 'b'}, action);
      }
      expect(
        (await db.select(db.tasks).get()).every(
          (t) => !t.deleted && t.completed && t.important,
        ),
        true,
      );
    },
  );
  test('Batch journal stays contiguous and rolls back across chunks', () async {
    await db.customStatement(
      """WITH RECURSIVE seq(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM seq WHERE i<300)
      INSERT INTO tasks(id,title,created_at) SELECT 't'||i,'Test',i FROM seq""",
    );
    final selected = {for (var i = 1; i <= 300; i++) 't$i'};
    final initial = await db.select(db.localIdentity).getSingle();
    await expectLater(
      repo.applyTasks({...selected, 'missing'}, TaskAction.important),
      throwsStateError,
    );
    expect(await db.select(db.syncOperations).get(), isEmpty);
    expect(await db.select(db.localIdentity).getSingle(), initial);
    expect(
      (await db.select(db.tasks).get()).any((row) => row.important),
      isFalse,
    );

    final undo = await repo.trashTasks(selected);
    await undo();
    final ops = await db
        .customSelect('SELECT * FROM sync_operations ORDER BY seq')
        .get();
    expect(ops.length, 600);
    for (final (i, op) in ops.indexed) {
      expect(op.read<int>('seq'), i + 1);
      expect(op.read<int>('clock'), i + 1);
      expect(op.read<String>('entity_id'), 't${i % 300 + 1}');
      final fields = jsonDecode(op.read<String>('fields'));
      expect(fields['deleted'], i < 300);
      if (i >= 300) {
        expect(fields['observed'], [
          [initial.deviceId, i - 299],
        ]);
      }
    }
    expect((await db.select(db.tasks).get()).any((t) => t.deleted), isFalse);
    final finalState = await db.select(db.localIdentity).getSingle();
    expect(finalState.nextSeq, 601);
    expect(finalState.logicalClock, 600);
  });

  test(
    'Batch completion keeps recurring successors and skips no-ops',
    () async {
      await repo.createTask(
        'daily',
        const TaskDraft(title: 'Daily', recurrence: 'daily', dueDay: day),
      );
      await repo.createTask('once', const TaskDraft(title: 'Once'));
      const selected = {'daily', 'once'};
      await repo.applyTasks(selected, TaskAction.complete);
      final after = await db.select(db.syncOperations).get();
      await repo.applyTasks(selected, TaskAction.complete);
      expect(await db.select(db.syncOperations).get(), after);
      expect(await db.select(db.tasks).get(), hasLength(3));
      await repo.applyTasks(selected, TaskAction.reopen);
      expect(await ids(TaskSort.newest), unorderedEquals(selected));
    },
  );

  testWidgets(
    'Calendar handles midnight, a backwards zone shift and long absence',
    (tester) async {
      var now = DateTime(2026, 12, 12, 23, 59, 59);
      final container = ProviderContainer(
        overrides: [localClockProvider.overrideWithValue(() => now)],
      );
      container.listen(todayProvider, (_, _) {});
      await tester.pump();
      expect(container.read(todayProvider).requireValue, day);
      now = DateTime(2026, 12, 13);
      await tester.pump(const Duration(seconds: 1));
      expect(container.read(todayProvider).requireValue, '2026-12-13');
      now = DateTime(2026, 12, 12, 22);
      await tester.pump(const Duration(minutes: 1));
      expect(container.read(todayProvider).requireValue, day);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = DateTime(2027, 1, 1);
      await tester.pump(const Duration(minutes: 2));
      expect(container.read(todayProvider).requireValue, day);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(container.read(todayProvider).requireValue, '2027-01-01');
      container.dispose();
    },
  );
  testWidgets('My Day review follows the clock, tasks and dismissal', (
    t,
  ) async {
    var now = DateTime(2026, 12, 12, 4, 59, 59);
    var dismissed = '';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(inputChannel, (
      call,
    ) async {
      switch (call.method) {
        case 'read':
          return true;
        case 'dismissed':
          return dismissed;
        case 'dismiss':
          dismissed = call.arguments as String;
      }
      return null;
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          localClockProvider.overrideWithValue(() => now),
        ],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('smart-view/day')));
    await t.pumpAndSettle();
    final card = find.byKey(const ValueKey('day-review'));
    Future<void> at(int hour) async {
      now = DateTime(2026, 12, 12, hour);
      await t.pump(const Duration(minutes: 1));
      await t.pumpAndSettle();
    }

    await repo.createTask(
      'a',
      const TaskDraft(title: 'Alpha', myDay: day, reminder: '2026-12-12T10:00'),
    );
    await t.pumpAndSettle();
    expect(card, findsNothing);
    await at(5);
    expect(find.text('Before noon · 1'), findsOneWidget);
    expect(
      t.getTopLeft(card).dy - t.getBottomLeft(find.textContaining('Today,')).dy,
      greaterThanOrEqualTo(12),
    );
    await at(12);
    expect(card, findsNothing);
    await repo.setDeleted('a', true);
    await at(18);
    expect(card, findsNothing);
    await repo.setDeleted('a', false);
    await t.pumpAndSettle();
    expect(find.text('Completed · 0 / 1'), findsOneWidget);
    final move = find.text('Move to tomorrow’s plan');
    await t.tap(move);
    await t.pumpAndSettle();
    await repo.setCompleted('a', true);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Move to tomorrow’s plan'));
    await t.pumpAndSettle();
    expect((await db.select(db.tasks).getSingle()).myDay, day);
    expect(find.text('Completed · 1 / 1'), findsOneWidget);
    expect(move, findsNothing);
    await t.tap(find.descendant(of: card, matching: find.byTooltip('Close')));
    await t.pumpAndSettle();
    expect(dismissed, '$day-pm');
    expect(card, findsNothing);
    await repo.setCompleted('a', false);
    await t.pumpAndSettle();
    expect(card, findsNothing);
    now = DateTime(2026, 12, 13, 19);
    await repo.createTask(
      'b',
      const TaskDraft(
        title: 'Beta',
        myDay: '2026-12-13',
        dueDay: '2026-12-13',
        reminder: '2026-12-13T21:00',
      ),
    );
    await t.pump(const Duration(minutes: 1));
    await t.pumpAndSettle();
    await t.tap(move);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Move to tomorrow’s plan'));
    await t.pumpAndSettle();
    final moved = await (db.select(
      db.tasks,
    )..where((t) => t.id.equals('b'))).getSingle();
    expect(
      (moved.myDay, moved.dueDay, moved.reminder),
      ('2026-12-14', '2026-12-13', '2026-12-13T21:00'),
    );
    expect(card, findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });
  testWidgets('Pick suggestions, sort, multi-select and undo trash', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.svoido.android/accessibility'),
      (call) async => call.arguments,
    );
    await repo.createTask('a', const TaskDraft(title: 'Alpha'));
    await repo.createTask('b', const TaskDraft(title: 'Beta'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      if (f.hitTestable().evaluate().isEmpty) await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('smart-view/day')));
    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.text('Suggestions'));
    await tap(find.byTooltip('Add to My Day').first);
    await tap(find.byTooltip('Add to My Day'));
    expect(find.text('No other open tasks'), findsOneWidget);
    await tap(find.byTooltip('Close'));
    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.text('Sort by'));
    await tap(find.text('Title'));
    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Beta')).dy),
    );
    Future<void> trash() async {
      await tester.longPress(find.text('Alpha'));
      await tester.pumpAndSettle();
      await tap(find.text('Beta'));
      expect(find.text('Selected · 2'), findsOneWidget);
      await tap(find.byTooltip('More').last);
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('Alpha'), findsNothing);
      expect(find.text('Beta'), findsNothing);
    }

    await trash();
    await tap(find.text('Undo'));
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    await trash();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
