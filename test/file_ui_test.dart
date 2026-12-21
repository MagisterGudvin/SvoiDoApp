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
import 'package:svoido/features/tasks/task.dart';
import 'package:flutter/services.dart';
import 'package:svoido/features/files/files.dart';

void main() {
  testWidgets('Attach, export, remove, preview, cancel and reimport a file', (
    tester,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    await LocalTasks(db).createTask('id', const TaskDraft(title: 'Travel'));
    final messenger = tester.binding.defaultBinaryMessenger;
    Uint8List? archive;
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    messenger.setMockMethodCallHandler(fileChannel, (call) async {
      switch (call.method) {
        case 'pick':
          return {
            'name': 'Trip.pdf',
            'mime': 'application/pdf',
            'bytes': bytes,
          };
        case 'save':
          archive = call.arguments['bytes'] as Uint8List;
          return true;
        case 'import':
          return {'bytes': archive};
        default:
          fail(call.method);
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(fileChannel, null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      if (f.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          f,
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Future<void> settings() async {
      await tap(find.byKey(const ValueKey('tab-0')));
      await tap(find.byTooltip('Profile menu'));
      await tap(find.text('Settings').last);
      await tap(find.text('Import and export'));
    }

    await tap(find.byKey(const ValueKey('tab-0')));
    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.byKey(const ValueKey('manage-lists')));
    await tap(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Tasks'),
      ),
    );
    await tap(find.text('Travel'));
    await tap(find.byTooltip('Attach a file'));
    await tap(find.text('From files'));
    expect((await db.select(db.attachments).getSingle()).name, 'Trip.pdf');
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));
    await settings();
    await tap(find.text('JSON backup'));
    expect(archive, isNotNull);
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));
    await tap(find.byKey(const ValueKey('tab-0')));
    await tap(find.byKey(const ValueKey('tasks-more')));
    await tap(find.byKey(const ValueKey('manage-lists')));
    await tap(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Tasks'),
      ),
    );
    await tap(find.text('Travel'));
    await tap(find.text('Trip.pdf'));
    await tap(find.text('Delete'));
    await tap(find.text('Delete').last);
    expect(await db.select(db.attachments).get(), isEmpty);
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));
    await settings();
    await tap(find.text('Import from file'));
    expect(find.textContaining('Attachments — 1'), findsOneWidget);
    await tap(find.text('Cancel'));
    expect(await db.select(db.attachments).get(), isEmpty);
    await tap(find.text('Import from file'));
    await tap(find.text('Add records'));
    expect((await db.select(db.attachments).getSingle()).payload, bytes);
    expect((await db.select(db.tasks).get()).length, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
}
