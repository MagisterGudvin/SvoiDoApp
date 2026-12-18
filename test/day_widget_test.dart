import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/day_widget.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Offline widget rejects stale actions, completes once and schedules the next occurrence', () async {
    final dir = await Directory.systemTemp.createTemp('day-widget');
    addTearDown(() => dir.delete(recursive: true));
    WorkspaceDatabase open() =>
        WorkspaceDatabase(NativeDatabase(File('${dir.path}/db')));
    final today = calendarDay(DateTime.now());
    var id = '', day = today;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late Map panel;
    late List alarms;
    messenger.setMockMethodCallHandler(dayChannel, (call) async {
      switch (call.method) {
        case 'start':
          return {'id': id, 'day': day};
        case 'dayPanel':
          panel = call.arguments as Map;
        case 'alarms':
          alarms = call.arguments as List;
        case 'complete':
          expect(call.arguments, 'ok');
        default:
          fail(call.method);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(dayChannel, null));
    await runDayWidget(open());
    expect(panel['rows'], isEmpty);
    final db = open();
    await db.createLocalProfile();
    final repo = LocalTasks(db);
    await repo.createTask(
      'a',
      TaskDraft(
        title: 'Read',
        note: 'private',
        important: true,
        myDay: today,
        reminder: '${today}T12:30',
        recurrence: 'daily',
      ),
    );
    await repo.createTask('b', TaskDraft(title: 'Trash', myDay: today));
    await repo.setDeleted('b', true);
    await repo.createTask('c', const TaskDraft(title: 'Tomorrow'));
    await db.close();
    for (final target in ['b', 'c', 'a']) {
      id = target;
      day = target == 'a' ? '2001-01-01' : today;
      await runDayWidget(open());
      expect(panel['rows'], [
        {'id': 'a', 'title': 'Read', 'important': 'true', 'time': '12:30'},
      ]);
    }
    day = today;
    await runDayWidget(open());
    expect(panel['rows'], isEmpty);
    expect(alarms.single['id'], isNot('a'));
    await runDayWidget(open());
    final verify = open();
    final rows = await verify.select(verify.tasks).get();
    expect(rows.length, 4);
    expect(rows.where((t) => t.completed).single.id, 'a');
    await verify.close();
  });

  test(
    'Widget limits active rows and keeps other dates and notes private',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.createLocalProfile();
      final repo = LocalTasks(db);
      const day = '2030-01-20';
      for (var i = 0; i < 9; i++) {
        await repo.createTask(
          'task$i',
          TaskDraft(
            title: 'Item $i',
            myDay: day,
            note: 'private',
            reminder: '2030-01-21T15:30',
          ),
        );
      }
      await repo.setCompleted('task8', true);
      final query = dayQuery(day);
      final tasks = await repo.watchTasks(query, includeNotes: false).first;
      final panel = dayPanel(day, await workspaceStrings('ru'), tasks);
      expect(panel['language'], 'ru');
      expect(panel['rows'], hasLength(6));
      expect(panel.toString(), isNot(contains('15:30')));
      expect(panel.toString(), isNot(contains('Item 8')));
      expect(panel.toString(), isNot(contains('private')));
    },
  );

  testWidgets('Widget add destination opens a My Day composer', (tester) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('My Day').first))
        .push('/view/day?add=1');
    await tester.pumpAndSettle();
    expect(
      tester.widget<QuickTaskComposer>(find.byType(QuickTaskComposer)).scope,
      TaskScope.day,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });
}
