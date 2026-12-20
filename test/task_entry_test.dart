import 'dart:async';

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/task_entry.dart';

class _SlowTasks extends LocalTasks {
  _SlowTasks(super.db);
  final firstRead = Completer<TaskDraft?>();
  final writesAllowed = Completer<void>();
  int reads = 0;

  @override
  Future<TaskDraft?> readDraft(String scope) =>
      ++reads == 1 ? firstRead.future : super.readDraft(scope);

  @override
  Future<void> saveDraft(String scope, TaskDraft? draft) async {
    await writesAllowed.future;
    await super.saveDraft(scope, draft);
  }
}

void main() {
  testWidgets(
    'Draft retry gates typing, closing hides IME before the write completes',
    (t) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      final tasks = _SlowTasks(db);
      await LocalTasks(db)
          .saveDraft('day:', const TaskDraft(title: 'Original'));
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            tasksProvider.overrideWithValue(tasks),
          ],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('smart-view/day')));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Add a task'));
      expect(tasks.reads, 1);
      await t.pump();
      expect(find.byType(TextField), findsNothing);
      expect(t.testTextInput.isVisible, isFalse);
      tasks.firstRead.completeError(StateError('Read failed'));
      await t.pumpAndSettle();
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(tasks.reads, 2);
      expect(find.text('Original'), findsOneWidget);
      expect(t.testTextInput.isVisible, isTrue);
      await t.enterText(find.byType(TextField).first, 'Edited');
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Save draft'));
      await t.idle();
      expect(t.testTextInput.isVisible, isFalse);
      expect(find.byType(QuickTaskComposer), findsOneWidget);
      tasks.writesAllowed.complete();
      await t.pumpAndSettle();
      expect(find.byType(QuickTaskComposer), findsNothing);
      expect((await tasks.readDraft('day:'))?.title, 'Edited');
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await db.close();
    },
  );

  test(
    'Shared text and URLs retain their content without breaking Unicode',
    () {
      final body = '😀' * 300;
      expect(sharedDraft(body, null)!.note, body);
      expect(sharedDraft(body, null)!.title, '${'😀' * 100}…');
      expect(
        sharedDraft('https://example.org', 'News')!.note,
        'https://example.org',
      );
      expect(
        sharedDraft('https://example.org', null)!.title,
        'https://example.org',
      );
      expect(sharedDraft(' a\r\nb\nc ', null)!.note, 'b\nc');
      expect(
        sharedDraft('https://example.org', null)!.note,
        'https://example.org',
      );
      expect(sharedDraft('  ', null), isNull);
      expect(sharedDraft('a' * 32001, null), isNull);
      expect(sharedDraft('a\u0000b', null), isNull);
    },
  );
  testWidgets('Failed plan submission keeps the date chosen at save time', (
    t,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    final tasks = LocalTasks(db);
    final list = await tasks.createList('Old list', '', null);
    await tasks.saveDraft('planned:', TaskDraft(title: 'Call', listId: list));
    await tasks.setListDeleted(list, true);
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('tab-2')));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Add a task'));
    await t.pumpAndSettle();
    final today = calendarDay(DateTime.now());
    await t.tap(find.byTooltip('Save task'));
    await t.pumpAndSettle();
    await t.tap(find.text('Today').last);
    await t.pumpAndSettle();
    expect(await db.select(db.tasks).get(), isEmpty);
    await t.tap(find.byTooltip('Save draft'));
    await t.pumpAndSettle();
    expect(find.byType(QuickTaskComposer), findsNothing);
    final saved = await tasks.readDraft('planned:');
    expect(saved?.dueDay, today);
    expect(saved?.title, 'Call');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    await db.close();
  });

  testWidgets('Cancel and save shared content leave the inbox draft intact', (
    t,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    final tasks = LocalTasks(db);
    await tasks.saveDraft('inbox:', const TaskDraft(title: 'Private draft'));
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    final router = GoRouter.of(t.element(find.text('My Day').first));
    const share = {'kind': 'share', 'body': 'Read\nhttps://example.org'};
    openTaskEntry(router, share);
    await t.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'Changed');
    await t.tap(find.text('Cancel').first);
    await t.pumpAndSettle();
    expect(await db.select(db.tasks).get(), isEmpty);
    expect((await tasks.readDraft('inbox:'))!.title, 'Private draft');
    openTaskEntry(router, share);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Edited');
    await t.tap(find.byTooltip('Save task'));
    await t.pumpAndSettle();
    expect(find.byType(QuickTaskComposer), findsNothing);
    final task = await db.select(db.tasks).getSingle();
    expect(task.title, 'Edited');
    expect(task.note, 'https://example.org');
    expect((await tasks.readDraft('inbox:'))!.title, 'Private draft');
    await openTaskEntry(router, {'kind': 'new'});
    await t.pumpAndSettle();
    expect(find.text('Private draft'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    await db.close();
  });
}
