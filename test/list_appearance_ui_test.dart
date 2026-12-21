import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/tasks/local_tasks.dart';

void main() {
  testWidgets(
    'List appearance previews changes, saves them locally and resets to app colours',
    (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      final store = AppearanceStore(db);
      await db.createLocalProfile();
      await store.set(null, const AppearanceStyle(accent: 1, opacity: 88));
      final id = await LocalTasks(db).createList('Cycling', '', null);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('manage-lists')));
      await tester.pumpAndSettle();
      final list = find.text('Cycling');
      await tester.ensureVisible(list);
      await tester.tap(list);
      await tester.pumpAndSettle();

      Future<void> openAppearance() async {
        await tester.tap(find.byTooltip('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        expect(find.text('List appearance'), findsOneWidget);
      }

      await openAppearance();
      final boxes = find.descendant(
        of: find.byType(TaskCardSurface),
        matching: find.byIcon(Icons.check_box_outline_blank_rounded),
      );
      expect(boxes, findsNWidgets(2));
      await tester.tap(boxes.first);
      await tester.pumpAndSettle();
      expect(boxes, findsOneWidget);
      expect(await db.select(db.tasks).get(), isEmpty);
      await tester.tap(find.text('Use app appearance'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Mint'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mint'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Background'));
      await tester.tap(find.text('Background'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Moonlit lake'));
      await tester.tap(find.byTooltip('Moonlit lake'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save appearance'));
      await tester.pumpAndSettle();
      final save = find.text('Save');
      final override = db.select(db.appearanceSettings)
        ..where((s) => s.listId.equals(id));
      final stored = await override.getSingle();
      expect((stored.accent, stored.pattern, stored.opacity), (2, 1, 88));
      expect(
        Theme.of(tester.element(find.byTooltip('Add a task')))
            .colorScheme
            .primary,
        SvoiDoDesign.accents[2],
      );
      await openAppearance();
      await tester.tap(find.text('Use app appearance'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(await override.getSingleOrNull(), isNull);
      expect(
        Theme.of(tester.element(find.byTooltip('Add a task')))
            .colorScheme
            .primary,
        SvoiDoDesign.accents[1],
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}
