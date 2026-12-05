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
          todayProvider.overrideWith((_) => Stream.value(day)),
        ],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Day'));
    await tester.pumpAndSettle();
    expect(find.text('Thursday, December 3'), findsOneWidget);
    expect(find.text('Pack bag'), findsNothing);
    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reopen'));
    await tester.pumpAndSettle();
    expect(find.text('Completed (1)'), findsNothing);
    await tester.tap(find.text('Pack bag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a step'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Pack charger');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect((await db.select(db.taskSteps).getSingle()).completed, true);
    await tester.tap(find.byTooltip('Mark important'));
    await tester.enterText(find.byType(TextField).last, 'Bring charger');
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
    expect(find.text('Четверг, 3 декабря'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
}
