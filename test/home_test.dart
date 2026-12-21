import 'package:svoido/features/home/list_symbols.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/home/home.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

void main() {
  testWidgets('Russian templates can be cancelled or edited before creation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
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
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.byKey(const ValueKey('manage-lists')));
    await tap(find.text('Шаблоны списков'));
    expect(
      tester
          .widgetList<ListSymbol>(find.byType(ListSymbol))
          .map((s) => s.symbol),
      [
        'home',
        'school',
        'sport',
        'rocket',
        'books',
        'bill',
      ].map((name) => listIcon(name)),
    );
    await tap(find.textContaining('Дом и семья'));
    expect(
      tester.widget<ListSymbol>(find.byType(ListSymbol)).symbol,
      listIcon('home'),
    );
    await tap(find.text('Отмена'));
    expect(await db.select(db.taskLists).get(), isEmpty);
    await tap(find.byTooltip('Ещё'));
    await tap(find.text('Шаблоны списков').last);
    await tap(find.textContaining('Дом и семья'));
    await tester.enterText(find.byType(TextField).first, 'Квартира');
    await tester.enterText(
      find.byType(TextFormField),
      'Купить хлеб\n\nЗабрать ключи',
    );
    await tester.pump();
    await tap(find.text('Значок'));
    await tap(find.text('Значки'));
    await tester.enterText(find.byType(TextField), 'книг');
    await tester.pumpAndSettle();
    await tap(find.byIcon(Icons.menu_book_rounded));
    expect(find.text('Купить хлеб\n\nЗабрать ключи'), findsOneWidget);
    await tap(find.text('Создать'));
    expect(find.text('Квартира'), findsOneWidget);
    expect(find.text('Купить хлеб'), findsOneWidget);
    expect(find.text('Забрать ключи'), findsOneWidget);
    expect((await db.select(db.tasks).get()).length, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
  testWidgets('Delete and restore a personal list through the trash screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    final repo = LocalTasks(db);
    final id = await repo.createList('Archive me', '', null);
    await repo.createList('Second', '', null);
    await repo.createTask('in-list', TaskDraft(title: 'Keep me', listId: id));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.byKey(const ValueKey('manage-lists')));
    await tap(find.byTooltip('More'));
    await tap(find.text('Manage lists'));
    await tap(find.byTooltip('Move down').first);
    expect(
      tester.getTopLeft(find.text('Second')).dy,
      lessThan(tester.getTopLeft(find.text('Archive me')).dy),
    );
    await tap(find.text('Archive me'));
    await tap(find.byTooltip('Delete list'));
    await tap(find.text('Delete'));
    expect(find.text('Archive me'), findsNothing);
    await tap(find.text('Recently deleted'));
    expect(find.text('Archive me'), findsOneWidget);
    expect(find.text('Keep me'), findsNothing);
    await tap(find.byTooltip('Restore list'));
    expect(find.text('Archive me'), findsNothing);
    await tap(find.byType(BackButton));
    expect(find.text('Archive me'), findsOneWidget);
    expect(find.text('Recently deleted'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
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
          of: find.widgetWithText(InkWell, 'Errands'),
          matching: find.text('1 task'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('My lists'));
      await tester.pumpAndSettle();
      expect(find.text('Errands'), findsNothing);
      await tester.tap(find.text('My lists'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage lists'));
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
