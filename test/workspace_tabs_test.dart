import 'package:svoido/app/backdrop.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/app/common.dart';
import 'package:go_router/go_router.dart';
import 'package:svoido/features/tasks/composer.dart';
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
    'Privacy policy opens offline in settings and returns to the dock',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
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
      await t.tap(find.byKey(const ValueKey('tab-3')));
      await t.pumpAndSettle();
      final tile = find.text('Политика конфиденциальности');
      await t.drag(find.byType(ListView).last, const Offset(0, -900));
      await t.pumpAndSettle();
      await t.ensureVisible(tile);
      await t.pumpAndSettle();
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.textContaining('@MagisterGudvin'), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('workspace-dock')), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );

  testWidgets('Russian creation labels stay centered at large text sizes', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final scale in [1.0, 1.8]) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Padding(
                padding: SvoiDoDesign.footerPadding,
                child: Column(
                  children: [
                    for (final label in ['Добавить задачу', 'Создать список'])
                      CreateButton(label: label, onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      for (final label in ['Добавить задачу', 'Создать список']) {
        final text = find.text(label);
        final button = find.ancestor(
          of: text,
          matching: find.byType(CreateButton),
        );
        expect(t.getCenter(text).dx, closeTo(160, 0.5));
        expect(t.getCenter(text).dy, closeTo(t.getCenter(button).dy, 0.5));
      }
    }
  });

  testWidgets('Task routes share the dock, add bar and retained tabs', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 850);
    t.view.viewPadding = const FakeViewPadding(bottom: 24);
    t.view.padding = const FakeViewPadding(bottom: 24);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    final repo = LocalTasks(db);
    final id = await repo.createList('Home', '🏡', null);
    for (var i = 0; i < 16; i++) {
      await repo.createList('List $i', '', null);
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    final dock = find.byKey(const ValueKey('workspace-dock'));
    final add = find.byTooltip('Add a task');
    final frame = t.getRect(dock), button = t.getRect(add);
    final router = GoRouter.of(t.element(dock));
    Future<void> tab(int index) async {
      await t.tap(find.byKey(ValueKey('tab-${index == 1 ? 0 : index}')));
      if (index == 1) {
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('tasks-more')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('manage-lists')));
      }
      await t.pumpAndSettle();
    }

    void checkLayout({bool day = false}) {
      final wall = find.ancestor(of: dock, matching: find.byType(Wallpaper));
      expect(wall, findsOneWidget);
      expect(t.getRect(wall), const Rect.fromLTWH(0, 0, 400, 850));
      expect(t.getRect(dock).bottom, 850 - 24 - 12);
      expect(
        find.descendant(
          of: dock,
          matching: find.byKey(const ValueKey('dock-avatar')),
        ),
        findsOneWidget,
      );
      final title = find.byWidgetPredicate(
        (w) => w is Text && w.style == SvoiDoDesign.screenTitle,
      );
      final create = find.byType(CreateButton);
      if (create.evaluate().isNotEmpty) {
        final label = find.descendant(of: create, matching: find.byType(Text));
        expect(t.getCenter(label).dx, closeTo(t.getCenter(create).dx, 0.5));
      }
      if (day) {
        expect(find.byType(TabBar), findsOneWidget);
      } else {
        final rect = t.getRect(title);
        expect(rect.left, greaterThanOrEqualTo(SvoiDoDesign.gutter));
        if (find
            .ancestor(of: title, matching: find.byType(AppBar))
            .evaluate()
            .isEmpty) {
          expect(rect.top, inInclusiveRange(56, 66));
        } else {
          expect(rect.center.dy, closeTo(SvoiDoDesign.toolbar / 2, 1));
        }
      }
      expect(t.getRect(dock), frame);
    }

    checkLayout(day: true);
    final more = find.byTooltip('More');
    final menuCenter = t.getCenter(more);
    await tab(2);
    checkLayout();
    expect(
      t
          .getTopLeft(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text('Plan'),
            ),
          )
          .dy,
      lessThan(20),
    );
    expect(t.getCenter(more), menuCenter);
    await tab(1);
    checkLayout();
    expect(t.getCenter(more), menuCenter);
    final store = AppearanceStore(db);
    await store.set(id, const AppearanceStyle(pattern: 2));
    await store.set(null, const AppearanceStyle(pattern: 4));
    await t.pumpAndSettle();
    int pattern() => t.widget<Wallpaper>(find.byType(Wallpaper)).style.pattern;
    for (final index in [1, 3, 2, 0, 1]) {
      await tab(index);
      expect(pattern(), 4);
      final scaffold = find
          .descendant(
            of: find.byType(Wallpaper),
            matching: find.byType(Scaffold),
          )
          .first;
      expect(t.widget<Scaffold>(scaffold).backgroundColor, Colors.transparent);
    }
    await store.set(null, const AppearanceStyle(pattern: 1));
    await t.pumpAndSettle();
    expect(pattern(), 1);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await t.pumpAndSettle();
    double offset() =>
        t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
    final before = offset();
    expect(before, greaterThan(0));
    for (final scope in TaskScope.values) {
      router.push(
        scope == TaskScope.list ? '/list/$id' : '/view/${scope.name}',
      );
      await t.pumpAndSettle();
      expect(t.getRect(dock), frame);
      checkLayout();
      expect(pattern(), scope == TaskScope.list ? 2 : 1);
      if (scope == TaskScope.list) {
        final title = t.getRect(find.text('Home'));
        final symbol = t.getRect(find.text('🏡'));
        expect(symbol.left - title.right, 8);
        expect(symbol.center.dy, closeTo(title.center.dy, 1));
      }
      expect(find.byType(FloatingActionButton), findsNothing);
      if ({TaskScope.search, TaskScope.done, TaskScope.trash}.contains(scope)) {
        expect(add, findsNothing);
      } else {
        expect(t.getRect(add), button);
        await t.tap(add);
        await t.pumpAndSettle();
        final form = t.widget<QuickTaskComposer>(
          find.byType(QuickTaskComposer),
        );
        expect(form.scope, scope);
        expect(form.listId, scope == TaskScope.list ? id : null);
        Rect tool(String label) => t.getRect(
          find
              .ancestor(
                of: find
                    .descendant(
                      of: find.byType(QuickTaskComposer),
                      matching: find.text(label),
                    )
                    .first,
                matching: find.byType(InkWell),
              )
              .first,
        );
        if (scope == TaskScope.list) {
          final left = tool('Important'), right = tool('My Day');
          expect(right.left - left.right, greaterThanOrEqualTo(8));
          expect(left.top - tool('List').bottom, greaterThanOrEqualTo(8));
        }
        await t.tap(find.byTooltip('Close'));
        await t.pumpAndSettle();
      }
      await tab(1);
      expect(router.canPop(), isFalse);
      expect(offset(), before);
    }
    router.push('/view/all');
    await t.pumpAndSettle();
    await tab(3);
    checkLayout();
    for (final route in ['/cloud', '/transfer']) {
      router.push(route);
      await t.pumpAndSettle();
      checkLayout();
      await tab(3);
      expect(router.canPop(), isFalse);
    }
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
    await db.close();
  });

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
        await t.tap(find.byKey(ValueKey('tab-${index == 1 ? 0 : index}')));
        if (index == 1) {
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('tasks-more')));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('manage-lists')));
        }
        await t.pumpAndSettle();
      }

      expect(find.bySemanticsLabel(RegExp('Александр')), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is Tooltip && w.message == 'Профиль'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Профиль')), findsOneWidget);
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
