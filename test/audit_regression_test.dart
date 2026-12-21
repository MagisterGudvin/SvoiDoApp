import 'dart:async';

import 'package:flutter/services.dart';

import 'dart:convert';

import 'package:drift/drift.dart'
    show DatabaseConnection, driftRuntimeOptions, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/files/files.dart';
import 'package:svoido/features/home/tab_preferences.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/recurrence.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';

class Disk implements JournalDisk {
  final files = <String, String>{};
  @override
  Future<void> put(String name, String s) async {
    files[name] = s;
  }

  @override
  Future<List<String>> list() async => files.keys.toList();
  @override
  Future<String> read(String name) async => files[name]!;
}

Future<WorkspaceDatabase> make() async {
  final db = WorkspaceDatabase(
    DatabaseConnection(
      NativeDatabase.memory(setup: configureSqlite),
      closeStreamsSynchronously: true,
    ),
  );
  await db.createLocalProfile();
  return db;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  test(
    'Large export, atomic size rejection and recovery of a legacy queue',
    () async {
      final db = await make();
      final other = await make();
      final repo = LocalTasks(db);
      final d = Disk();
      addTearDown(db.close);
      addTearDown(other.close);
      final draft = TaskDraft(title: 'Item', note: 'a' * 524288);
      await repo.createTask('a', draft);
      for (final csv in [false, true]) {
        final bytes = await DataTransfer(db).export(csv: csv);
        expect(bytes, isNotEmpty);
      }
      final huge = TaskDraft(title: 'Item', note: 'a' * 2097152);
      await expectLater(
        repo.createTask('b', huge),
        throwsA(isA<JournalSizeError>()),
      );
      final op = await db.select(db.syncOperations).getSingle();
      final fields = jsonDecode(op.fields) as Map;
      fields['note'] = huge.note;
      await db
          .update(db.syncOperations)
          .write(SyncOperationsCompanion(fields: Value(jsonEncode(fields))));
      await db.update(db.tasks).write(TasksCompanion(note: Value(huge.note)));
      final sync = DiskSync(db);
      await expectLater(
        sync.sync('one', d, consent: true),
        throwsFormatException,
      );
      await repo.editTask(
        'a',
        huge,
        const TaskDraft(title: 'Item', note: 'short'),
      );
      await repo.createTask('b', const TaskDraft(title: 'More'));
      expect((await sync.sync('one', d)).sent, 3);
      expect((await DiskSync(other).sync('one', d, consent: true)).received, 3);
      expect(
        (await LocalTasks(other).watchTask('a').first)!.draft.note,
        'short',
      );
    },
  );
  test('repeat lifecycle', () async {
    final db = await make();
    final r = LocalTasks(db, clock: () => DateTime(2026, 1, 1, 10));
    const orig = TaskDraft(
      title: 'Old',
      dueDay: '2026-01-01',
      recurrence: 'daily',
      reminder: '2026-01-01T11:00',
    );
    await r.createTask('first', orig);
    await r.setCompleted('first', true);
    await r.setCompleted('first', false);
    await r.editTask(
      'first',
      orig,
      const TaskDraft(
        title: 'New',
        dueDay: '2026-01-08',
        recurrence: 'weekly',
        reminder: '2026-01-08T14:00',
      ),
    );
    await r.setCompleted('first', true);
    final child = (await r.watchTask(successorId('first')).first)!.draft;
    expect(child.title, 'New');
    expect(child.dueDay, '2026-01-15');
    expect(child.recurrence, 'weekly');
    expect(
      (await r.watchAlarmSchedule().first).single.time,
      '2026-01-15T14:00',
    );
    await db.close();
  });
  test('clean receiver long history', () async {
    final a = await make();
    final b = await make();
    final r = LocalTasks(a);
    final d = Disk();
    await r.createTask('x', const TaskDraft(title: 'x'));
    var old = const TaskDraft(title: 'x');
    for (var i = 0; i < 85; i++) {
      final next = TaskDraft(title: 'x', note: '$i${'z' * 400000}');
      await r.editTask('x', old, next);
      old = next;
    }
    await r.editTask('x', old, const TaskDraft(title: 'short'));
    expect((await DiskSync(a).sync('one', d, consent: true)).sent, 87);
    expect((await DiskSync(b).sync('one', d, consent: true)).received, 87);
    expect((await DiskSync(b).sync('one', d)).received, 0);
    expect((await b.select(b.tasks).getSingle()).title, 'short');
    await a.close();
    await b.close();
  }, timeout: const Timeout(Duration(minutes: 3)));
  testWidgets('confirmed draft chip lifecycle', (t) async {
    final db = await make();
    try {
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

      await tap(find.byTooltip('Add a task'));
      t.testTextInput.enterText('Книга завтра');
      await t.pumpAndSettle();
      await tap(find.byType(FilterChip).last);
      expect(
        t.widget<FilterChip>(find.byType(FilterChip).last).selected,
        isTrue,
      );
      await tap(find.byTooltip('Save draft'));
      final x = await db.select(db.quickDrafts).getSingle();
      expect(x.dueDay, isNotNull);
      await tap(find.byTooltip('Add a task'));

      await tap(find.byTooltip('Save task'));
      final row = await db.select(db.tasks).getSingle();
      expect(row.dueDay, x.dueDay);
    } finally {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    }
  });
  testWidgets('stale editor after external edit', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.svoido.android/accessibility'),
      (call) async => 5000,
    );
    final db = await make();
    final r = LocalTasks(db);
    const old = TaskDraft(title: 'Old title');
    await r.createTask('x', old);
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 8),
    );
    await t.tap(find.text('Old title'));
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 8),
    );
    await r.editTask('x', old, const TaskDraft(title: 'Other device'));
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 8),
    );
    expect(find.text("Other device"), findsOneWidget);
    await t.tap(find.byTooltip('More'));
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 8),
    );
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 8),
    );
    expect(find.text("Old title"), findsNothing);
    await t.tap(find.text('Delete').last);
    await t.pump(const Duration(milliseconds: 20));
    await t.pump(const Duration(milliseconds: 450));
    expect((await db.select(db.tasks).getSingle()).deleted, isTrue);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await db.close();
  });
  testWidgets('delayed tabs read', (t) async {
    final raw = Completer<String>();
    final saved = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(inputChannel, (
      call,
    ) async {
      if (call.method == 'readTabs') return raw.future;
      if (call.method == 'writeTabs') saved.add(call.arguments);
      return null;
    });
    final c = ProviderContainer();
    final p = TabPreferences()
      ..hidden.add('view/day')
      ..icons = true;
    c.read(tabsProvider);
    await t.pump(const Duration(milliseconds: 650));
    raw.complete(jsonEncode(p));
    await t.pump();
    await c
        .read(tabsProvider.notifier)
        .edit((it) => it.last = 'view/important');
    expect(jsonDecode(saved.last as String), containsPair('icons', true));
    expect(jsonDecode(saved.last as String)['hidden'], ['view/day']);
    c.dispose();
  });
  for (final label in ['selection', 'unicode', 'dirty']) {
    testWidgets(label, (t) async {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.svoido.android/accessibility'),
        (call) async => 5000,
      );
      final db = await make();
      final r = LocalTasks(db);
      await r.createTask(
        'a',
        const TaskDraft(title: 'Original', important: true),
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 8),
      );
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 8),
        );
      }

      Future<void> clear() async {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
        await db.close();
      }

      try {
        if (label == 'selection') {
          final important = find.byKey(const ValueKey('smart-view/important'));
          await t.ensureVisible(important);
          await t.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 8),
          );
          await tap(important);
          await t.longPress(find.text('Original'));
          await t.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 8),
          );
          await r.setImportant('a', false);
          await t.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 8),
          );
          expect(find.text("Original"), findsNothing);
          await tap(find.byTooltip('More'));
          await t.tap(find.text('Delete'));
          await t.pump();
          await t.pump(const Duration(milliseconds: 500));
          await t.pump();
          expect((await db.select(db.tasks).getSingle()).deleted, isFalse);
        } else if (label == 'unicode') {
          await tap(find.byTooltip('Add a task'));
          final title = 'e\u0301' * 251;
          await t.enterText(find.byType(TextField).first, title);
          await t.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 8),
          );
          final input = t
              .widget<TextField>(find.byType(TextField).first)
              .controller!
              .text;
          await t.tap(find.byTooltip('Save task'));
          await t.pump();
          await t.pump(const Duration(milliseconds: 450));
          expect(input.characters.length, 251);
          expect(find.textContaining("Name too long"), findsOneWidget);
        } else if (label == 'dirty') {
          await tap(find.text('Original'));
          await t.enterText(find.byType(TextField).first, 'Changed');
          await t.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 8),
          );
          await tap(find.byTooltip('More'));
          await tap(find.text('Delete'));
          for (var i = 0; i < 8; i++) {
            await t.pump(const Duration(milliseconds: 110));
          }
          expect(find.text('Changed'), findsOneWidget);
          expect((await db.select(db.tasks).getSingle()).deleted, isFalse);
        }
      } finally {
        await clear();
      }
    });
  }
}
