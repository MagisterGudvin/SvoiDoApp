import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';

void main() {
  testWidgets('Can decline the cloud choice and capture two tasks offline', (
    tester,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SvoiDo'), findsOneWidget);
    await tester.tap(find.text('Yandex Disk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue on this device'));
    await tester.pumpAndSettle();
    expect(find.text('Local profile'), findsOneWidget);
    await tester.tap(find.text('My Day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a task'));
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
}
