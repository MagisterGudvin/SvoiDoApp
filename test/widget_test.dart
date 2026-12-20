import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/profile/yandex_screen.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  testWidgets('Brand stays at the same height when onboarding becomes ready', (
    t,
  ) async {
    final session = StreamController<LocalProfile?>();
    final db = openTestWorkspace();
    addTearDown(db.close);
    addTearDown(session.close);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          profileProvider.overrideWith((ref) => session.stream),
        ],
        child: const SvoiDoApp(),
      ),
    );
    final loading = t.getCenter(find.byType(BrandMark));
    session.add(null);
    await t.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
    expect(t.getCenter(find.byType(BrandMark)), loading);
  });
  testWidgets('Double submit in a step dialog must not close task details', (
    t,
  ) async {
    final db = openTestWorkspace();
    await db.createLocalProfile();
    await LocalTasks(db).createTask('x', const TaskDraft(title: 'Task x'));
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.byKey(const ValueKey('manage-lists')));
    await tap(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Tasks'),
      ),
    );
    await tap(find.text('Task x'));
    await tap(find.text('Add a step'));
    await t.enterText(find.byType(TextFormField).last, 'A step');
    await t.pump();
    final button = find.widgetWithText(FilledButton, 'Save').last;
    final point = t.getCenter(button);
    await t.tap(button);
    await t.tapAt(point);
    await t.pumpAndSettle();
    expect(find.text('Add a step'), findsOneWidget);
    expect(await db.select(db.taskSteps).get(), hasLength(1));
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await db.close();
  });
  testWidgets(
    'Cold start shows the brand without onboarding controls or a spinner',
    (tester) async {
      final db = openTestWorkspace();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            profileProvider.overrideWith((ref) => const Stream.empty()),
          ],
          child: const SvoiDoApp(),
        ),
      );
      expect(find.text('SvoiDo'), findsOneWidget);
      expect(find.text('Get started'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      // Appearance starts alongside the pending profile. Dispose its Drift
      // subscription and flush the query-store cleanup in the test clock.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );

  testWidgets(
    'Declined notifications leave the task editable, repeat survives a draft',
    (tester) async {
      final db = openTestWorkspace();
      await db.createLocalProfile();
      final messenger = tester.binding.defaultBinaryMessenger;
      var allowed = false;
      messenger.setMockMethodCallHandler(
        reminderChannel,
        (call) async => allowed,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(reminderChannel, null),
      );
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
      await tap(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.text('Tasks'),
        ),
      );
      await tap(find.byTooltip('Add a task'));
      await tester.enterText(find.byType(TextField).first, 'Read book');
      await tester.pumpAndSettle();
      await tap(find.text('Reminder'));
      await tap(find.text('In an hour'));
      expect((await db.select(db.quickDrafts).getSingle()).reminder, isNull);
      await tap(find.text('Close').last);
      expect(find.text('Reminder'), findsOneWidget);
      allowed = true;
      await tap(find.text('Reminder'));
      await tap(find.text('In an hour'));
      await tap(find.text('Repeat'));
      await tap(find.text('Weekly'));
      await tap(find.byTooltip('Save draft'));
      await tap(find.byTooltip('Add a task'));
      expect(find.text('Weekly'), findsOneWidget);
      await tap(find.byTooltip('Save task'));
      await tap(find.byTooltip('Close'));
      expect(find.textContaining('Weekly', findRichText: true), findsOneWidget);
      final row = await db.select(db.tasks).getSingle();
      expect(row.reminder, isNotNull);
      expect(row.recurrence, 'weekly');
      await tap(find.text('Read book'));
      await tap(find.text('Weekly'));
      await tap(find.text('Does not repeat'));
      await tap(find.byTooltip('Save'));
      expect((await db.select(db.tasks).getSingle()).recurrence, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
  testWidgets('Can decline the cloud choice and capture two tasks offline', (
    tester,
  ) async {
    final db = openTestWorkspace();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(accountChannel, (call) async {
      expect(call.method, 'status');
      return {'state': 'disabled'};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(accountChannel, null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SvoiDo'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a profile'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('@MagisterGudvin'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('About cloud sync'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About cloud sync').hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('disabled in this build'), findsOneWidget);
    expect(find.text('Connect Yandex ID'), findsNothing);
    await tester.tap(find.text('Continue on this device'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Local profile')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('smart-view/day')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add a task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Draft');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save draft'));
    await tester.pumpAndSettle();
    expect(await db.select(db.tasks).get(), isEmpty);
    await tester.tap(find.byTooltip('Add a task'));
    await tester.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    await tester.tap(find.byTooltip('Discard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(await db.select(db.quickDrafts).get(), isEmpty);
    await tester.tap(find.byTooltip('Add a task'));
    await tester.pumpAndSettle();
    for (final title in ['Milk', 'Post a letter']) {
      await tester.enterText(find.byType(TextField).first, title);
      await tester.pump();
      await tester.tap(find.byTooltip('Save task'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Post a letter'), findsOneWidget);
    expect(
      (await db.select(db.tasks).get()).every(
        (t) => t.myDay != null && t.dueDay == null,
      ),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
  testWidgets(
    'Can start and quick-add in Russian at a narrow width with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ru')];
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final db = openTestWorkspace();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Начать'));
      await tester.pumpAndSettle();
      final device = find.text('Продолжить на устройстве');
      await tester.ensureVisible(device);
      await tester.pumpAndSettle();
      await tester.tap(device);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Добавить задачу'));
      await tester.pumpAndSettle();
      // Android adjusts the usable area as soon as the keyboard opens.
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Позвонить в библиотеку',
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Сохранить задачу'));
      await tester.pumpAndSettle();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Закрыть'));
      await tester.pumpAndSettle();
      expect(find.text('Позвонить в библиотеку'), findsOneWidget);
      await tester.tap(find.byTooltip('Меню профиля'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Настройки').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Оформление'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Оформление'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Тема'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Тема'), findsOneWidget);
      expect(find.text('Светлая'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}

WorkspaceDatabase openTestWorkspace() => WorkspaceDatabase(
  DatabaseConnection(
    NativeDatabase.memory(setup: configureSqlite),
    closeStreamsSynchronously: true,
  ),
);
