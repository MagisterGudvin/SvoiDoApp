import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/home/home.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

void main() {
  testWidgets(
    'Can collapse lists and move a counted list from the home screen',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      final repo = LocalTasks(db);
      await db.createLocalProfile();
      final listId = await repo.createList('Errands', '', null);
      final groupId = await repo.createGroup('Weekend');
      await repo.createTask('shop', TaskDraft(title: 'Bread', listId: listId));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(
            localizationsDelegates: Strings.localizationsDelegates,
            supportedLocales: Strings.supportedLocales,
            home: HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Errands'),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('My lists'));
      await tester.pumpAndSettle();
      expect(find.text('Errands'), findsNothing);
      await tester.tap(find.text('My lists'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage lists'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Errands'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.tap(find.text('No group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekend').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Finish editing lists'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekend'));
      await tester.pumpAndSettle();

      expect(find.text('Shopping'), findsOneWidget);
      final stored = await db.select(db.taskLists).getSingle();
      expect((stored.id, stored.groupId), (listId, groupId));
      expect((await db.select(db.tasks).getSingle()).listId, listId);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}
