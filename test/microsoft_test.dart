import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/files/files.dart';

Uint8List sample({
  String title = 'Проверить',
  String due = '2027-01-03',
  bool partial = false,
}) => utf8.encode(
  jsonEncode({
    'value': [
      {
        'id': 'L+1=',
        'displayName': 'Работа',
        'tasks': [
          {
            'id': 't/2+',
            'title': title,
            'status': 'completed',
            'importance': 'high',
            'createdDateTime': '2026-03-01T10:01:02.0000000Z',
            'dueDateTime': {
              'dateTime': '${due}T00:00:00.0000000',
              'timeZone': 'Tokyo Standard Time',
            },
            'body': {'contentType': 'text', 'content': 'Строка\n📝'},
            'isReminderOn': true,
            'recurrence': {'pattern': {}},
            'checklistItems': [
              {'id': 's+', 'displayName': 'Звонок', 'isChecked': true},
            ],
          },
        ],
      },
      {'id': 'L+2=', 'displayName': 'Home', 'tasks': []},
    ],
    if (partial) '@odata.nextLink': 'https://example.org',
  }),
);

void main() {
  test('Selected lists, notes, date, completed steps and retries survive a portable backup', () async {
    final db = WorkspaceDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.createLocalProfile();
    final repo = DataTransfer(db);
    final source = MicrosoftTodo.decode(sample());
    expect(source.length, 2);
    final plan = await source.preview(repo, {0});
    expect(plan.count, 3);
    expect(await db.select(db.tasks).get(), isEmpty);
    await repo.apply(plan);
    final task = await db.select(db.tasks).getSingle();
    expect(task.listId, (await db.select(db.taskLists).getSingle()).id);
    expect(task.completed && task.important, isTrue);
    expect(task.dueDay, '2027-01-03');
    expect(task.note, 'Строка\n📝');
    expect(task.reminder, isNull);
    expect(task.recurrence, isNull);
    final step = await db.select(db.taskSteps).getSingle();
    expect(step.taskId, task.id);
    expect(step.completed, isTrue);
    final retry = await MicrosoftTodo.decode(sample(title: 'Changed'))
        .preview(repo, {0, 1});
    expect(retry.skipped, 3);
    expect(retry.number('list'), 1);
    await repo.apply(retry);
    expect((await db.select(db.tasks).getSingle()).title, 'Проверить');
    expect((await repo.preview(await repo.export(csv: false))).skipped, 4);
    expect((await db.select(db.syncOperations).get()).length, 4);
  });
  test(
    'Incomplete exports and invalid dates cannot create partial lists',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.createLocalProfile();
      expect(
        () => MicrosoftTodo.decode(sample(partial: true)),
        throwsFormatException,
      );
      await expectLater(
        MicrosoftTodo.decode(sample(due: '2027-02-29'))
            .preview(DataTransfer(db), {0, 1}),
        throwsFormatException,
      );
      expect(await db.select(db.taskLists).get(), isEmpty);
    },
  );
  testWidgets(
    'Microsoft import requires a selection, preview and explicit approval',
    (t) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(fileChannel, (call) async {
        expect(call.method, 'import');
        return {'bytes': sample()};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(fileChannel, null));
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.byTooltip('Profile menu'));
      await tap(find.text('Settings').last);
      await tap(find.text('Import and export'));
      for (final action in ['Cancel', 'Add records']) {
        await tap(find.text('Import from Microsoft To Do'));
        expect(
          t
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Review'))
              .onPressed,
          isNull,
        );
        await tap(find.text('Работа'));
        await tap(find.text('Review'));
        expect(find.textContaining('Tasks — 1'), findsOneWidget);
        expect(await db.select(db.tasks).get(), isEmpty);
        await tap(find.text(action));
      }
      expect((await db.select(db.taskLists).getSingle()).name, 'Работа');
      expect((await db.select(db.tasks).getSingle()).title, 'Проверить');
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
}
