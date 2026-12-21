import 'dart:io';

import 'package:svoido/features/profile/yandex_identity.dart';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  for (final linked in [false, true]) {
    testWidgets(
      '20 app remounts and pause/resume cycles keep the same offline workspace, linked=$linked',
      (t) async {
        final messenger = t.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(accountChannel, (call) async {
          expect(call.method, 'status');
          return linked
              ? {'state': 'connected', 'account': 'one', 'name': 'Иван 🌙'}
              : {'state': 'local'};
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(accountChannel, null),
        );
        final dir = Directory.systemTemp.createTempSync('svoido-life');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/test.sqlite');
        for (var i = 0; i < 20; i++) {
          final db = WorkspaceDatabase(
            DatabaseConnection(
              NativeDatabase(file, setup: configureSqlite),
              closeStreamsSynchronously: true,
            ),
          );
          final tasks = LocalTasks(db);
          final style = AppearanceStore(db);
          if (i == 0) {
            await db.createLocalProfile();
            await tasks.createTask(
              'id',
              TaskDraft(
                title: '🌙 100% _ &',
                myDay: calendarDay(DateTime.now()),
              ),
            );
            await tasks.saveDraft('inbox:', const TaskDraft(title: 'Draft ✍'));
            await style.set(
              'view/day',
              const AppearanceStyle(pattern: 3, accent: 2),
            );
          }
          await t.pumpWidget(
            ProviderScope(
              overrides: [databaseProvider.overrideWithValue(db)],
              child: const SvoiDoApp(),
            ),
          );
          await t.pumpAndSettle();
          expect(find.text('Get started'), findsNothing);
          expect(
            find.bySemanticsLabel(
              RegExp(linked ? 'Hello, Иван 🌙!' : 'Local profile'),
            ),
            findsOneWidget,
          );
          await t.tap(find.byKey(const ValueKey('smart-view/day')));
          await t.pumpAndSettle();
          for (final state in [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            t.binding.handleAppLifecycleStateChanged(state);
          }
          await t.pumpAndSettle();
          expect(find.text('🌙 100% _ &'), findsOneWidget);
          expect((await tasks.readDraft('inbox:'))?.title, 'Draft ✍');
          expect(t.widget<Wallpaper>(find.byType(Wallpaper)).style.pattern, 3);
          expect(await db.select(db.syncOperations).get(), hasLength(2));
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump();
          await db.close();
          if (const bool.fromEnvironment("MEASURE_RSS") && (i + 1) % 5 == 0) {
            stdout.writeln(
              "LIFECYCLE linked=$linked cycles=${i + 1} rssMiB=${ProcessInfo.currentRss ~/ 1048576}",
            );
          }
        }
      },
    );
  }
}
