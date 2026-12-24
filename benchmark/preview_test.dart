import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/settings/wall_settings.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:svoido/features/tasks/focus.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/profile/yandex_identity.dart';

void main() {
  for (final theme in [DisplayTheme.dark, DisplayTheme.light]) {
    testWidgets('capture ${theme.name}', (t) async {
      await t.runAsync(() async {
        for (final font in ['Roboto', 'MaterialIcons']) {
          final loader = FontLoader(font);
          for (final file
              in font == 'Roboto'
                  ? [
                      'Roboto-Regular.ttf',
                      'Roboto-Medium.ttf',
                      'Roboto-Bold.ttf',
                    ]
                  : ['MaterialIcons-Regular.otf']) {
            loader.addFont(
              File(
                '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/$file',
              ).readAsBytes().then((b) => ByteData.sublistView(b)),
            );
          }
          await loader.load();
        }
      });
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.svoido.android/accessibility'),
        (call) async => 5000,
      );
      t.view.physicalSize = const Size(390, 790);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(setup: configureSqlite),
          closeStreamsSynchronously: true,
        ),
      );
      const day = '2030-01-20';
      t.platformDispatcher.localesTestValue = const [Locale('ru')];
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      final root = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: root,
          child: ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              localClockProvider.overrideWithValue(() => DateTime.parse(day)),
            ],
            child: const SvoiDoApp(),
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> capture(String page) async {
        await t.runAsync(() async {
          final img =
              await (root.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1);
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          await File('docs/previews/modern-$page-${theme.name}.png')
              .writeAsBytes(data!.buffer.asUint8List());
          img.dispose();
        });
      }

      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      if (theme == DisplayTheme.dark) {
        await tap(find.text('Начать'));

        await tap(find.text('Продолжить на устройстве'));
      } else {
        await db.createLocalProfile();
      }
      await LocalProfiles(db).setLanguage(AppLanguage.ru);
      await LocalProfiles(db).setTheme(theme);
      final repo = LocalTasks(db);
      await LocalProfiles(db).rename('Алексей');

      final home = await repo.createList(
        'Дом',
        'icon:home:1',
        null,
        initialTasks: ['Купить молоко', 'Позвонить родителям'],
      );
      final work = await repo.createList('Работа', 'icon:work:0', null);
      await repo.createList(
        'Личные проекты',
        'icon:rocket:2',
        null,
        initialTasks: ['Составить план'],
      );
      await repo.createList('Здоровье', 'icon:health:4', null);
      await repo.createList('Обучение', 'icon:books:3', null);
      for (final name in [
        'Обновить документацию',
        'Подготовить релиз',
        'Исправить баги',
        'Доработать дизайн',
        'Купить билеты',
      ]) {
        await repo.createTask(
          name,
          TaskDraft(
            title: name,
            listId: work,
            important: name == 'Доработать дизайн',
            dueDay: name == 'Исправить баги' ? day : null,
          ),
        );
      }
      for (final name in [
        'Тренировка',
        'Проверить почту',
        'Подготовить презентацию',
        'Завершить сборку SvoiDo',
      ]) {
        await repo.createTask(
          name,
          TaskDraft(
            title: name,
            myDay: day,
            reminder: name.startsWith('Завершить') ? '${day}T16:00' : null,
            listId: name == 'Тренировка' ? home : work,
            dueDay: name.startsWith('Завершить') ? day : null,
            note: 'Проверить финальные исправления, протестировать на устройстве и подготовить релиз.',
          ),
        );
      }
      await repo.setCompleted('Проверить почту', true);
      await t.pumpAndSettle();
      await capture('tabs');
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, -214));
      await t.pumpAndSettle();
      await capture('scroll');
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, 600));
      await t.pumpAndSettle();
      final workTab = find.byKey(ValueKey('smart-$work'));
      await t.ensureVisible(workTab);
      await t.pumpAndSettle();
      await tap(workTab);
      await capture('selected');
      await t.longPress(workTab);
      await t.pumpAndSettle();
      await capture('tabmenu');
      await t.tapAt(const Offset(12, 510));
      await t.pumpAndSettle();
      final dayTab = find.byKey(const ValueKey('smart-view/day'));
      await t.ensureVisible(dayTab);
      await t.pumpAndSettle();
      await tap(dayTab);
      final press = await t.startGesture(
        t.getCenter(find.byIcon(Icons.expand_more).first),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(milliseconds: 220));

      await press.up();
      await t.pumpAndSettle();
      await capture('day');
      await tap(find.byTooltip('Добавить задачу'));
      final input = find.byType(TextField).last;
      await t.enterText(input, 'Хлеб 21.01.2030 в 18');
      await t.pumpAndSettle();
      await capture('create');
      await t.enterText(input, '');
      await t.pumpAndSettle();

      await tap(find.byTooltip('Закрыть'));
      await tap(find.text('Завершить сборку SvoiDo'));
      await capture('edit');
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(reminderChannel, (call) async => true);
      messenger.setMockMethodCallHandler(
        focusChannel,
        (call) async => {
          'id': 'Завершить сборку SvoiDo',
          'length': 1500000,
          'elapsed': 240000,
          'running': true,
        },
      );
      await db
          .into(db.taskTimers)
          .insert(
            const TaskTimer(taskId: 'Завершить сборку SvoiDo', minutes: 25),
          );
      await t.pumpAndSettle();
      final start = find.text('Начать выполнение');
      await t.ensureVisible(start);
      await t.pumpAndSettle();
      await tap(start);
      await capture('timer');
      await tap(find.byType(BackButton));
      messenger.setMockMethodCallHandler(focusChannel, null);
      messenger.setMockMethodCallHandler(reminderChannel, null);
      await tap(find.byType(BackButton));
      await tap(find.byKey(const ValueKey('tab-3')));
      await capture('settings');
      messenger.setMockMethodCallHandler(
        accountChannel,
        (call) async => {'state': 'local'},
      );
      await tap(find.text('Яндекс Диск'));
      await capture('disk');
      await tap(find.byType(BackButton));
      messenger.setMockMethodCallHandler(accountChannel, null);
      await t.drag(find.byType(ListView).first, const Offset(0, -280));
      await t.pumpAndSettle();
      await capture('settings-scroll');

      await tap(find.byKey(const ValueKey('tab-2')));
      await capture('plan');
      await tap(find.byKey(const ValueKey('tab-0')));
      await tap(find.byKey(const ValueKey('tasks-more')));
      await tap(find.byKey(const ValueKey('manage-lists')));
      await capture('lists');
      await tap(find.text('Создать список'));

      await tap(find.text('Отмена'));
      await tap(find.text('Работа'));
      if (theme == DisplayTheme.dark) await capture('work');
      await tap(find.byTooltip('Ещё'));
      await tap(find.text('Оформление'));
      await capture('list-appearance');
      await tap(find.byType(BackButton));
      Future<void> deleteTask(String title) async {
        await tap(find.text(title));
        await tap(find.byIcon(Icons.more_vert));
        await tap(find.text('Удалить'));
        await t.tap(find.text('Удалить').last);
      }

      await deleteTask('Купить билеты');
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 110));
      }
      await t.pump(const Duration(milliseconds: 1200));
      expect(find.text('Отменить'), findsOneWidget);
      expect(find.text('Отменить можно ещё 4 сек.'), findsOneWidget);
      await capture('list');
      await tap(find.text('Отменить'));
      expect(find.text('Купить билеты'), findsOneWidget);
      await tap(find.byType(BackButton));
      await tap(find.byKey(const ValueKey('tab-0')));
      await deleteTask('Тренировка');
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 110));
      }
      expect(find.text('Отменить'), findsOneWidget);
      expect(
        t.getBottomLeft(find.byType(SnackBar)).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byTooltip('Добавить задачу')).dy),
      );
      await tap(find.text('Отменить'));
      expect(find.text('Тренировка'), findsOneWidget);
      await AppearanceStore(db).set(
        null,
        AppearanceStyle(
          accent: 2,
          opacity: 82,
          wall: defaultWall.change(motif: 6),
        ),
      );
      await t.pumpAndSettle();
      if (theme == DisplayTheme.dark) {
        await capture('custom');
        final all = find.byKey(const ValueKey('smart-view/all'));
        await t.ensureVisible(all);
        await t.pumpAndSettle();
        await tap(all);
        await t.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -206),
        );
        await t.pumpAndSettle();
        await capture('wall-scroll');
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    });
  }
}
