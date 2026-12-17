import 'dart:io';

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
  testWidgets('Input request frames and form builds during a keyboard slide', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    final field = find.byType(TextField).first;
    final add = find.byTooltip('Add a task');
    const tick = Duration(milliseconds: 16);
    Future<int> framesUntil(bool shown) async {
      for (var n = 0; n < 60; n++) {
        if (t.testTextInput.isVisible == shown) return n;
        await t.pump(tick);
      }
      throw StateError('No change in keyboard request');
    }

    for (var run = 1; run <= 4; run++) {
      await t.tap(add);
      final open = await framesUntil(true);
      await t.pumpAndSettle();
      var previous = t.widget<TextField>(field);
      var rebuilt = 0;
      final time = Stopwatch()..start();
      for (var step = 1; step <= 15; step++) {
        t.view.viewInsets = FakeViewPadding(bottom: 18.0 * step);
        await t.pump(tick);
        final current = t.widget<TextField>(field);
        if (!identical(current, previous)) rebuilt++;
        previous = current;
      }
      time.stop();
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Close'));
      final close = await framesUntil(false);
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      stdout.writeln(
        'IME_APP run=$run openFrames=$open closeFrames=$close '
        'rebuilt=$rebuilt slideUs=${time.elapsedMicroseconds}',
      );
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await db.close();
  });
}
