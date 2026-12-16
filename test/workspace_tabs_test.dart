import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  testWidgets(
    'Tabs preserve scroll position and day state at 320 dp and large text',
    (t) async {
      t.view.physicalSize = const Size(320, 720);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      final profile = LocalProfiles(db);
      await profile.rename('Александр Александрович');
      await profile.setLanguage(AppLanguage.ru);
      final repo = LocalTasks(db);
      for (var i = 0; i < 30; i++) {
        await repo.createList(
          'Длинное название списка для проверки $i',
          '',
          null,
        );
      }
      final day = calendarDay(DateTime.now());
      await repo.createTask(
        'first',
        TaskDraft(title: 'Сохранить договор', myDay: day),
      );
      await repo.setCompleted('first', true);
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tab(int index) async {
        await t.tap(find.byKey(ValueKey('tab-$index')));
        await t.pumpAndSettle();
      }

      expect(find.textContaining('Александр'), findsOneWidget);
      await t.tap(find.byIcon(Icons.expand_more));
      await t.pumpAndSettle();
      expect(find.text('Сохранить договор'), findsOneWidget);
      await tab(1);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await t.pumpAndSettle();
      double offset() => t
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(0));
      await tab(2);
      // A retained tab must refresh from SQLite after becoming visible again.
      await repo.createTask(
        'changed',
        TaskDraft(title: 'Новая задача', myDay: day),
      );
      await tab(3);
      await tab(1);
      expect(offset(), before);
      await tab(0);
      expect(find.text('Новая задача'), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Сохранить договор'),
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Сохранить договор'));
      await t.pumpAndSettle();
      expect(find.text('Редактировать задачу'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Договор');
      t.view.viewInsets = const FakeViewPadding(bottom: 270);
      await t.pumpAndSettle();
      expect(
        t.getBottomRight(find.byTooltip('Сохранить')).dy,
        lessThanOrEqualTo(450),
      );
      await t.tap(find.byTooltip('Сохранить'));
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(find.text('Договор'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
}
