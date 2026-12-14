import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  test('Undo text meets AA on tinted surfaces', () {
    for (final mode in Brightness.values) {
      for (final theme in [
        for (var i = 0; i < SvoiDoDesign.accents.length; i++)
          SvoiDoDesign.theme(mode, accent: i),
        for (final rgb in [0, 0x808080, 0xffffff, 0xff0000, 0x00ff00, 0x0000ff])
          SvoiDoDesign.theme(mode, rgb: rgb, amoled: true),
      ]) {
        final background =
            theme.snackBarTheme.backgroundColor!.computeLuminance() + .05;
        for (final color in [
          theme.colorScheme.primary,
          theme.colorScheme.onSurface,
          theme.colorScheme.onSurfaceVariant,
        ]) {
          final text = color.computeLuminance() + .05;
          expect(
            text > background ? text / background : background / text,
            greaterThanOrEqualTo(4.5),
            reason: '$mode $color',
          );
        }
      }
    }
  });
  test(
    'Undo preserves rows, rejects stale batches and survives restart in trash',
    () async {
      final dir = await Directory.systemTemp.createTemp('undo');
      addTearDown(() => dir.delete(recursive: true));
      WorkspaceDatabase open() => WorkspaceDatabase(
        NativeDatabase(File('${dir.path}/test.db'), setup: configureSqlite),
      );
      var db = open();
      addTearDown(() => db.close());
      await db.createLocalProfile();
      final tasks = LocalTasks(db);
      final list = await tasks.createList('List', '', null);
      final steps = StepsRepository(db);
      await tasks.createTask(
        'a',
        TaskDraft(
          title: 'A',
          listId: list,
          note: 'Note',
          dueDay: '2027-12-15',
          reminder: '2027-12-15T12:00',
        ),
      );
      await steps.add('step', 'a', 'Water plants');
      await steps.complete('step', true);
      final original = await db.select(db.tasks).getSingle();
      final step = await db.select(db.taskSteps).getSingle();
      await (await steps.trash('step'))();
      await (await tasks.trashList(list))();
      final undo = await tasks.trashTasks({'a'});
      expect(await tasks.watchReminders().first, isEmpty);
      await undo();
      expect(await db.select(db.tasks).getSingle(), original);
      expect(await db.select(db.taskSteps).getSingle(), step);
      expect(await tasks.watchReminders().first, hasLength(1));
      await expectLater(undo(), throwsStateError);
      await tasks.createTask('b', const TaskDraft(title: 'B'));
      final batch = await tasks.trashTasks({'a', 'b'});
      await tasks.setDeleted('a', false);
      final last = await tasks.trashTasks({'a'});
      await expectLater(batch(), throwsStateError);
      expect((await db.select(db.tasks).get()).every((t) => t.deleted), isTrue);
      await last();
      await tasks.trashTasks({'a'});
      await db.close();
      db = open();
      expect((await db.select(db.tasks).get()).every((t) => t.deleted), isTrue);
      await LocalTasks(db).applyTasks({'a', 'b'}, TaskAction.restore);
      expect(await db.select(db.tasks).get(), contains(original));
      expect(await db.select(db.taskSteps).getSingle(), step);
    },
  );
  const channel = MethodChannel('app.svoido.android/accessibility');
  testWidgets('Closing during countdown leaves one recoverable deletion', (
    t,
  ) async {
    final dir = Directory.systemTemp.createTempSync('svoido-countdown');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');
    WorkspaceDatabase open() =>
        WorkspaceDatabase(NativeDatabase(file, setup: configureSqlite));
    final db = open();
    await db.createLocalProfile();
    final tasks = LocalTasks(db);
    await tasks.createTask('id', const TaskDraft(title: 'Offline'));
    final messenger = GlobalKey<ScaffoldMessengerState>();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.arguments,
    );
    await t.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: messenger,
        theme: SvoiDoDesign.theme(Brightness.light),
        home: const Scaffold(),
      ),
    );
    final undo = await tasks.trashTasks({'id'});
    await showTaskUndo(
      messenger.currentState!,
      'Task deleted',
      'Undo',
      'Error',
      undo,
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Undo'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await db.close();
    await t.pump(const Duration(seconds: 6));
    final reopened = open();
    expect((await reopened.select(reopened.tasks).getSingle()).deleted, isTrue);
    expect(await reopened.select(reopened.syncOperations).get(), hasLength(2));
    await LocalTasks(reopened).setDeleted('id', false);
    expect(
      (await reopened.select(reopened.tasks).getSingle()).title,
      'Offline',
    );
    await reopened.close();
  });
  testWidgets(
    'Reduced motion expires the first action and keeps the next usable',
    (t) async {
      final messenger = GlobalKey<ScaffoldMessengerState>();
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => call.arguments,
      );
      t.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        t.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await t.pumpWidget(
        MaterialApp(scaffoldMessengerKey: messenger, home: const Scaffold()),
      );
      final restored = <String>[];
      for (final id in ['A', 'B']) {
        await showTaskUndo(
          messenger.currentState!,
          id,
          'Undo',
          'Error',
          () async {
            restored.add(id);
          },
        );
        await t.pumpAndSettle();
      }
      expect(find.text('A'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(restored, ['B']);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
  testWidgets(
    'Queued actions get independent Android timeouts and do not rebuild the page',
    (t) async {
      final messenger = GlobalKey<ScaffoldMessengerState>();
      final binary = t.binding.defaultBinaryMessenger;
      binary.setMockMethodCallHandler(channel, (call) async => 10000);
      addTearDown(() => binary.setMockMethodCallHandler(channel, null));
      t.view.physicalSize = const Size(320, 680);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var builds = 0;
      final restored = <String>[];
      await t.pumpWidget(
        MaterialApp(
          theme: SvoiDoDesign.theme(Brightness.dark, rgb: 0x001122),
          scaffoldMessengerKey: messenger,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              viewInsets: const EdgeInsets.only(bottom: 180),
            ),
            child: child!,
          ),
          home: Scaffold(
            floatingActionButton: FloatingActionButton(
              onPressed: () {},
              child: const Icon(Icons.add),
            ),
            body: Builder(
              builder: (_) {
                builds++;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      Future<void> show(String id) => showTaskUndo(
        messenger.currentState!,
        'Задача удалена',
        'Отменить',
        'Ошибка',
        () async {
          restored.add(id);
        },
        subject: id,
      );
      Future<void> enter() async {
        await t.pump();
        await t.pump(const Duration(milliseconds: 200));
        await t.pump();
      }

      await show('A');
      await enter();
      await show('B');
      await t.pump();
      final before = builds;
      await t.pump(const Duration(seconds: 6));
      expect(builds, before);
      expect(
        t.getBottomLeft(find.byType(SnackBar)).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byType(FloatingActionButton)).dy),
      );
      expect(find.text('A', findRichText: true), findsOneWidget);
      await t.tap(find.text('Отменить'));
      await enter();
      await enter();
      expect(restored, ['A']);
      expect(find.text('B', findRichText: true), findsOneWidget);
      await t.pump(const Duration(seconds: 9));
      expect(find.text('Отменить'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(find.text('Отменить'), findsNothing);
      expect(restored, ['A']);
    },
  );
}
