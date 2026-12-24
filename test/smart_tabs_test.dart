import 'package:svoido/features/settings/appearance_store.dart';

import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/home/tab_preferences.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/task_list.dart';

void main() {
  test('Tab symbols default on and preserve an explicit opt-out', () {
    expect(TabPreferences().icons, isTrue);
    final saved = TabPreferences().toJson()..remove('icons');
    expect(TabPreferences.fromJson(saved).icons, isTrue);
    saved['icons'] = false;
    expect(TabPreferences.fromJson(saved).icons, isFalse);
  });
  for (final size in [1, 5, 20, 50, 100]) {
    test('Stable tab order and visibility with $size lists', () {
      final ids = List.generate(size, (i) => 'id$i');
      final prefs = TabPreferences()..last = ids.last;
      prefs.order.addAll(ids.reversed);
      prefs.pinned.add(ids.first);
      prefs.hidden.add('view/day');
      final restored = TabPreferences.fromJson(jsonDecode(jsonEncode(prefs)));
      expect(restored.arrange(ids), [
        allTab,
        ids.first,
        ...ids.skip(1).toList().reversed,
        'view/important',
        'view/planned',
      ]);
      expect(restored.arrange(ids, includeHidden: true), hasLength(size + 4));
      expect(restored.last, ids.last);
    });
  }
  testWidgets(
    'Swipe, list actions, counts, restart, delete and undo across tabs',
    (t) async {
      t.view.physicalSize = const Size(390, 790);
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
      final id = await repo.createList('Home', 'icon:home:1', null);
      await AppearanceStore(db)
          .set(id, const AppearanceStyle(pattern: 2, accent: 2));
      final work = await repo.createList('Work', '', null);
      await repo.createTask(
        'a',
        TaskDraft(
          title: 'Tea',
          listId: id,
          important: true,
          dueDay: '2027-01-01',
          reminder: '2027-01-01T15:10',
        ),
      );
      String? saved;
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(inputChannel, (call) async {
        if (call.method == 'readTabs') return saved;
        if (call.method == 'writeTabs') saved = call.arguments as String;
        return null;
      });
      messenger.setMockMethodCallHandler(
        const MethodChannel('app.svoido.android/accessibility'),
        (call) async => 5000,
      );
      Future<void> start() async {
        await t.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const SvoiDoApp(),
          ),
        );
        await t.pumpAndSettle();
      }

      Finder tab(String id) => find.byKey(ValueKey('smart-$id'));
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      TaskListScreen page() =>
          t.widget<TaskListScreen>(find.byType(TaskListScreen));
      await start();
      final strip = t.widget<TabBar>(find.byType(TabBar));
      expect(strip.dividerHeight, 0);
      expect(strip.indicatorSize, TabBarIndicatorSize.tab);
      expect((strip.indicator! as ShapeDecoration).shape, isA<StadiumBorder>());
      expect(page().scope, TaskScope.all);
      expect(
        find.descendant(of: tab(allTab), matching: find.text('1')),
        findsOneWidget,
      );
      final bell = find.byIcon(Icons.notifications_none);
      expect(bell, findsOneWidget);
      final reminder = t.widget<Text>(
        find.ancestor(of: bell, matching: find.byType(Text)).first,
      );
      final label = reminder.textSpan!.toPlainText();
      expect(label, contains(':10'));
      expect(label, isNot(contains('2027')));
      Color badge(String key) {
        final count = find.descendant(of: tab(key), matching: find.text('1'));
        final chip = t.widget<Container>(
          find.ancestor(of: count, matching: find.byType(Container)).first,
        );
        return (chip.decoration! as ShapeDecoration).color!;
      }

      Color? numberColor(String key) => t
          .widget<Text>(find.descendant(of: tab(key), matching: find.text('1')))
          .style!
          .color;
      final ink = numberColor(allTab);
      expect(numberColor(id), ink);
      final active = badge(allTab), inactive = badge(id);
      ColorScheme palette(Type type) =>
          Theme.of(t.element(find.byType(type))).colorScheme;
      final initial = palette(TabBar);
      final destination = SvoiDoDesign.theme(
        initial.brightness,
        accent: 2,
      ).colorScheme;
      expect(destination.primary, isNot(initial.primary));
      void checkSwipeColor() {
        final x = strip.controller!.animation!.value;
        expect(x, inExclusiveRange(0, 1));
        final expected = ColorScheme.lerp(initial, destination, x);
        expect(palette(TabBar).primary, expected.primary);
        final dockIcon = find.descendant(
          of: find.byKey(const ValueKey('tab-0')),
          matching: find.byType(Icon),
        );
        expect(t.widget<Icon>(dockIcon).color, expected.primary);
        final indicator = t.widget<DecoratedBox>(
          find.byKey(const ValueKey('dock-indicator')),
        );
        expect(indicator.decoration, SvoiDoDesign.tabIndicator(expected));
        expect(
          palette(CreateButton).primaryContainer,
          expected.primaryContainer,
        );
        expect(palette(TabBar).primary, isNot(initial.primary));
        expect(palette(TabBar).primary, isNot(destination.primary));
      }

      final drag = await t.startGesture(const Offset(330, 400));
      await drag.moveBy(const Offset(-30, 0));
      await t.pump();
      await drag.moveBy(const Offset(-110, 0));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const ValueKey('wallpaper-swipe')), findsOneWidget);
      expect(badge(id), isNot(inactive));
      expect(badge(allTab), isNot(active));
      expect(numberColor(id), ink);
      expect(numberColor(allTab), ink);
      checkSwipeColor();
      await drag.moveBy(const Offset(55, 0));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      checkSwipeColor();
      await drag.cancel();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('wallpaper-swipe')), findsNothing);
      expect(palette(TabBar).primary, initial.primary);
      await tap(tab(allTab));
      final journal = await db.select(db.syncOperations).get();
      for (final dx in [-285.0, 285.0]) {
        await t.drag(find.text('Tea'), Offset(dx, 0));
        await t.pumpAndSettle();
        expect(page().listId, dx < 0 ? id : null);
        expect(
          palette(TabBar).primary,
          dx < 0 ? destination.primary : initial.primary,
        );
        expect(await db.select(db.syncOperations).get(), journal);
        expect(find.byType(SnackBar), findsNothing);
      }
      await t.dragFrom(const Offset(320, 400), const Offset(-290, 0));
      await t.pumpAndSettle();
      expect(page().listId, id);
      expect(jsonDecode(saved!)['last'], id);
      await t.drag(
        find.byIcon(Icons.check_box_outline_blank_rounded),
        const Offset(270, 0),
      );
      await t.pumpAndSettle();
      expect(page().scope, TaskScope.all);
      await t.drag(find.byIcon(Icons.star_rounded), const Offset(-270, 0));
      await t.pumpAndSettle();
      expect(page().listId, id);
      // A new tap must reach the label while the strip is still centering.
      for (final target in [work, id, allTab, id]) {
        await t.tap(tab(target).hitTestable());
        await t.pump(const Duration(milliseconds: 45));
      }
      await t.pumpAndSettle();
      expect(page().listId, id);
      expect(palette(TabBar).primary, destination.primary);
      for (var i = 0; i < 6; i++) {
        await t.flingFrom(
          const Offset(190, 400),
          Offset(i.isEven ? -150 : 150, 0),
          2200,
        );
        await t.pump(const Duration(milliseconds: 150));
      }
      await t.pumpAndSettle();
      expect(
        jsonDecode(saved!)['last'],
        page().listId ?? 'view/${page().scope.name}',
      );
      await t.ensureVisible(tab(id));
      await t.pumpAndSettle();
      await t.tap(tab(id));
      await t.pump(const Duration(milliseconds: 45));
      await tap(find.byTooltip('Add a task'));
      expect(
        t.widget<QuickTaskComposer>(find.byType(QuickTaskComposer)).listId,
        id,
      );
      await tap(find.byTooltip('Close'));
      final dim = find.byKey(const ValueKey('tab-menu-dim'));
      final panel = find.byKey(const ValueKey('tab-menu-panel'));
      for (final back in [false, true]) {
        await t.longPress(tab(work));
        await t.pumpAndSettle();
        expect(t.getRect(dim), const Rect.fromLTWH(0, 0, 390, 790));
        expect(t.widget<Material>(panel).elevation, 0);
        expect(t.widget<Material>(panel).shape, isNull);
        expect(
          t.getTopLeft(panel).dy,
          greaterThan(t.getBottomLeft(tab(work)).dy),
        );
        if (back) {
          await t.binding.handlePopRoute();
        } else {
          await t.tapAt(const Offset(20, 500));
        }
        await t.pumpAndSettle();
        expect(dim, findsNothing);
        expect(panel, findsNothing);
        expect(page().listId, id);
      }
      await t.longPress(tab(id));
      await t.pumpAndSettle();
      await tap(find.text('Rename'));
      await t.enterText(find.byType(TextField), 'House');
      await tap(find.text('Save'));
      expect(page().listId, id);
      expect(find.text('House'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await start();
      expect(page().listId, id);
      await t.longPress(tab(id));
      await t.pumpAndSettle();
      await tap(find.text('Delete list'));
      await t.tap(find.text('Delete'));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(page().scope, TaskScope.all);
      expect(tab(id), findsNothing);
      await t.tap(tab(work));
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
      await t.pump();
      await tap(find.text('Undo'));
      expect(page().listId, work);
      await tap(tab(id));
      expect(find.text('Tea'), findsOneWidget);
      await tap(find.byTooltip('New list'));
      await t.enterText(find.byType(TextField), 'Books');
      await t.pumpAndSettle();
      await tap(find.text('Create'));
      expect(
        page().listId,
        (await db.select(db.taskLists).get())
            .singleWhere((l) => l.name == 'Books')
            .id,
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
  testWidgets(
    'Tabs retain independent scroll positions, adapt to reordered or hidden lists',
    (t) async {
      t.view.physicalSize = const Size(390, 790);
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
      final id = await repo.createList(
        'Books',
        '',
        null,
        initialTasks: List.generate(32, (i) => 'Title $i'),
      );
      final other = await repo.createList('Work', '', null);
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      Finder tab(String id) => find.byKey(ValueKey('smart-$id'));
      double offset() => t
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .pixels;
      await tap(tab(id));
      await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await t.pumpAndSettle();
      final panels = find.byType(GlassPanel);
      expect(panels, findsNWidgets(2));
      final content = t.getRect(find.byType(CustomScrollView));
      for (final panel in panels.evaluate()) {
        final band = find.byWidget(panel.widget);
        final blur = find.descendant(
          of: band,
          matching: find.byType(BackdropFilter),
        );
        expect(blur, findsNothing);
        final bottom = (panel.widget as GlassPanel).bottom;
        expect(
          find.descendant(
            of: band,
            matching: find.byKey(
              ValueKey(bottom ? 'dock-shade' : 'header-shade'),
            ),
          ),
          findsOneWidget,
        );
        expect(content.overlaps(t.getRect(band)), isTrue);
      }
      final before = offset();
      expect(before, greaterThan(0));
      await tap(tab(other));
      expect(offset(), 0);
      await tap(tab(id));
      expect(offset(), before);
      await t.longPress(tab(id));
      await t.pumpAndSettle();
      await tap(find.text('Change order'));
      final row = find.byKey(ValueKey('order-$id'));
      final handle = find.descendant(
        of: row,
        matching: find.byIcon(Icons.drag_handle),
      );
      final drag = await t.startGesture(t.getCenter(handle));
      await t.pump();
      await drag.moveBy(const Offset(0, 22));
      await t.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 5; i++) {
        await drag.moveBy(const Offset(0, 12));
        await t.pump(const Duration(milliseconds: 90));
      }
      await t.pump(const Duration(milliseconds: 250));
      await drag.up();
      await t.pumpAndSettle();
      expect(
        t.getTopLeft(row).dy,
        greaterThan(t.getTopLeft(find.byKey(ValueKey('order-$other'))).dy),
      );
      await tap(find.descendant(of: row, matching: find.byTooltip('Hide tab')));
      await tap(find.byType(BackButton));
      expect(tab(id), findsNothing);
      expect(
        t.widget<TaskListScreen>(find.byType(TaskListScreen)).scope,
        TaskScope.all,
      );
      expect((await db.select(db.tasks).get()), hasLength(32));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
  testWidgets('Unavailable start tab falls back to the last visible tab', (
    t,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    final prefs = TabPreferences()
      ..last = 'view/day'
      ..start = 'removed';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      inputChannel,
      (call) async => call.method == 'readTabs' ? jsonEncode(prefs) : null,
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.widget<TaskListScreen>(find.byType(TaskListScreen)).scope,
      TaskScope.day,
    );
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await db.close();
  });
  testWidgets(
    'Narrow Russian tabs and menu survive 20 restarts and text scaling',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      addTearDown(t.view.reset);
      t.platformDispatcher.localesTestValue = const [Locale('ru')];
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      final repo = LocalTasks(db);
      final title = 'Проект 🚀 ' * 10;
      final id = await repo.createList(title.trim(), '', null);
      final tab = find.byKey(ValueKey('smart-$id'));
      final prefs = TabPreferences()
        ..last = id
        ..icons = true;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        inputChannel,
        (call) async => call.method == 'readTabs' ? jsonEncode(prefs) : null,
      );
      for (var i = 0; i < 20; i++) {
        t.platformDispatcher.textScaleFactorTestValue = [
          1.0,
          1.3,
          1.5,
          2.0,
        ][i % 4];
        await t.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const SvoiDoApp(),
          ),
        );
        await t.pumpAndSettle();
        expect(
          t.widget<TaskListScreen>(find.byType(TaskListScreen)).listId,
          id,
        );
        expect(t.getSize(tab).height, greaterThanOrEqualTo(48));
        if (i < 4) {
          await t.longPress(tab.hitTestable());
          await t.pumpAndSettle();
          final menu = find.byKey(const ValueKey('tab-menu-panel'));
          expect(t.getRect(menu).bottom, lessThanOrEqualTo(640));
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
          expect(menu, findsNothing);
        }
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
      }
      await db.close();
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
