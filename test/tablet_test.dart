import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  testWidgets(
    'Tablet keeps the draft on resize and guards task and dock changes',
    (t) async {
      t.view.physicalSize = const Size(1280, 800);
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
      final repo = LocalTasks(db);
      for (final id in ['Alpha', 'Beta']) {
        await repo.createTask(
          id,
          TaskDraft(title: id, dueDay: calendarDay(DateTime.now())),
        );
      }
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

      final hint = find.text('Выберите задачу в списке');
      expect(hint, findsOneWidget);
      await tap(find.text('Alpha'));
      expect(t.getCenter(find.text('Beta')).dx, lessThan(520));
      expect(t.getCenter(find.byType(TextField).first).dx, greaterThan(520));
      await t.enterText(find.byType(TextField).first, 'Gamma');
      await t.pumpAndSettle();
      for (final f in [
        find.text('Beta'),
        find.byKey(const ValueKey('tab-3')),
      ]) {
        await tap(f);
        await tap(find.text('Продолжить ввод'));
        expect(find.text('Gamma'), findsOneWidget);
      }
      for (final size in [const Size(800, 1280), const Size(840, 600)]) {
        t.view.physicalSize = size;
        await t.pumpAndSettle();
        expect(find.text('Gamma'), findsOneWidget);
        expect(
          find.text('Beta'),
          size.width < 840 ? findsNothing : findsOneWidget,
        );
      }
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await tap(find.text('Продолжить ввод'));
      await tap(find.text('Сохранить'));
      expect(hint, findsOneWidget);
      expect(find.text('Gamma'), findsOneWidget);
      await tap(find.byKey(const ValueKey('tab-2')));
      t.view.physicalSize = const Size(800, 1280);
      await t.pumpAndSettle();
      await tap(find.text('Beta'));
      t.view.physicalSize = const Size(1280, 800);
      await t.pumpAndSettle();
      expect(find.text('Gamma'), findsOneWidget);
      expect(find.byType(TextField), findsWidgets);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(hint, findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await db.close();
    },
  );
}
