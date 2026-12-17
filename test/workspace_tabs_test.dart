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
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  testWidgets(
    'Composer overlays stable day and plan controls during IME transitions',
    (t) async {
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      t.view.viewPadding = const FakeViewPadding(bottom: 24);
      t.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(t.view.reset);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      await LocalProfiles(db).setLanguage(AppLanguage.ru);
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      Rect? dayButton;
      for (final i in [0, 2]) {
        final tab = find.byKey(ValueKey('tab-$i'));
        await t.tap(tab);
        await t.pumpAndSettle();
        final add = find.byTooltip('Добавить задачу');
        final dock = find.byKey(const ValueKey('workspace-dock'));
        final surface =
            t.widget<DecoratedBox>(dock).decoration as ShapeDecoration;
        expect(surface.shadows, anyOf(isNull, isEmpty));
        final frame = t.getRect(dock);
        expect(frame.left, 16);
        expect(frame.right, 344);
        expect(frame.bottom, 780 - 24 - 12);
        final bar = t.getRect(tab);
        expect(bar.height, greaterThanOrEqualTo(48));
        expect(bar.width, greaterThanOrEqualTo(48));
        final button = t.getRect(add);
        expect(button.bottom, lessThan(frame.top));
        dayButton ??= button;
        expect(button, dayButton);
        await t.tap(add);
        await t.pumpAndSettle();
        final field = find.byType(TextField).first;
        final editor = t.widget<TextField>(field);
        for (final height in [80.0, 180.0, 280.0]) {
          t.view.padding = const FakeViewPadding();
          t.view.viewInsets = FakeViewPadding(bottom: height);
          await t.pump();
          expect(t.widget<TextField>(field), same(editor));
          expect(t.getRect(dock), frame);
          expect(t.getRect(tab), bar);
          expect(t.getRect(add), button);
        }
        final rect = t.getRect(field);
        expect(rect.bottom, lessThan(500));
        await t.enterText(field, 'Задача');
        await t.pumpAndSettle();
        expect(t.getRect(field), rect);
        expect(t.getRect(add), button);
        await t.enterText(field, '');
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Закрыть'));
        await t.pump(const Duration(milliseconds: 80));
        expect(t.getRect(tab), bar);
        t.view.resetViewInsets();
        t.view.padding = const FakeViewPadding(bottom: 24);
        await t.pumpAndSettle();
        expect(t.getRect(add), button);
        expect(t.getRect(tab), bar);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );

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
      expect(
        find.byWidgetPredicate((w) => w is Tooltip && w.message == 'Настройки'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Настройки'), findsOneWidget);
      expect(
        t.getSize(find.byKey(const ValueKey('tab-3'))).height,
        greaterThanOrEqualTo(48),
      );
      await t.tap(find.byTooltip('Добавить задачу'));
      await t.pumpAndSettle();
      expect(t.getSize(find.text('Напоминание')).width, greaterThan(100));
      await t.tap(find.byTooltip('Закрыть'));
      await t.pumpAndSettle();
      void checkRoundedHeader(IconData arrow) {
        final ink = t.widget<InkWell>(
          find
              .ancestor(of: find.byIcon(arrow), matching: find.byType(InkWell))
              .first,
        );
        expect(
          ink.customBorder,
          const RoundedRectangleBorder(
            borderRadius: SvoiDoDesign.controlRadius,
          ),
        );
      }

      checkRoundedHeader(Icons.expand_more);
      await t.tap(find.byIcon(Icons.expand_more));
      await t.pumpAndSettle();
      expect(find.text('Сохранить договор'), findsOneWidget);
      checkRoundedHeader(Icons.expand_less);
      await tab(1);
      expect(
        t
            .widget<InkWell>(find.widgetWithText(InkWell, 'Мои списки'))
            .borderRadius,
        SvoiDoDesign.controlRadius,
      );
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
      final field = find.byType(TextField).first;
      await t.enterText(field, 'Дог');
      await t.pumpAndSettle();
      final beforeTyping = t.widget<TextField>(field);
      await t.enterText(field, 'Договор');
      await t.pump();
      expect(t.widget<TextField>(field), same(beforeTyping));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.enterText(field, '  ');
      await t.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Сохранить');
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await t.enterText(field, 'Договор');
      await t.pumpAndSettle();
      final beforeKeyboard = t.widget<TextField>(field);
      for (final height in [90.0, 180.0, 270.0]) {
        t.view.viewInsets = FakeViewPadding(bottom: height);
        await t.pump();
        expect(t.widget<TextField>(field), same(beforeKeyboard));
      }
      await t.pumpAndSettle();
      expect(
        t.getBottomRight(find.byTooltip('Сохранить')).dy,
        lessThanOrEqualTo(450),
      );
      t.view.physicalSize = const Size(640, 320);
      t.view.viewInsets = const FakeViewPadding(bottom: 160);
      await t.pumpAndSettle();
      expect(t.getBottomRight(find.byTooltip('Сохранить')).dy, lessThan(160));
      expect(
        t.getSize(find.byType(ListView).first).height,
        greaterThanOrEqualTo(96),
      );
      await t.tap(find.byTooltip('Сохранить'));
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      final saved = await (db.select(
        db.tasks,
      )..where((task) => task.id.equals('first'))).getSingle();
      expect(saved.title, 'Договор');
      t.view.physicalSize = const Size(320, 720);
      await t.pumpAndSettle();
      expect(find.text('Договор'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
}
