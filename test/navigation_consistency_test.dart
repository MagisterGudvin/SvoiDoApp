import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/files/files.dart' show fileChannel;
import 'package:svoido/features/settings/data_summary.dart';
import 'package:svoido/features/settings/panel_settings.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/l10n/strings.dart';

void main() {
  Future<void> start(
    WidgetTester t,
    Widget child, {
    Future<(int?, int?)> Function()? sizes,
  }) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await db.close();
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          if (sizes != null) storageSizesProvider.overrideWithValue(sizes),
        ],
        child: child,
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'Dock moves between scaffolds, retargets and respects reduced motion',
    (t) async {
      await start(t, const SvoiDoApp());
      Finder tab(int i) => find.byKey(ValueKey('tab-$i'));
      double x() =>
          t.getCenter(find.byKey(const ValueKey('dock-indicator'))).dx;
      final left = t.getCenter(tab(0)).dx, right = t.getCenter(tab(3)).dx;
      expect(x(), closeTo(left, 0.1));
      await t.tap(tab(3));
      await t.pump();
      expect(x(), closeTo(left, 0.1));
      await t.pump(const Duration(milliseconds: 70));
      final mid = x();
      expect(mid, greaterThan(left));
      expect(mid, lessThan(right));
      await t.tap(tab(0));
      await t.pump();
      expect(x(), closeTo(mid, 0.1));
      await t.pumpAndSettle();
      expect(x(), closeTo(left, 0.1));
      t.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        t.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await t.pumpAndSettle();
      await t.tap(tab(2));
      await t.pump();
      expect(x(), closeTo(t.getCenter(tab(2)).dx, 0.1));
      await t.pumpAndSettle();
    },
  );

  testWidgets('Settings opens My data with progress until metadata arrives', (
    t,
  ) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      fileChannel,
      (call) async => null,
    );
    final sizes = Completer<(int?, int?)>();
    await start(t, const SvoiDoApp(), sizes: () => sizes.future);
    await t.tap(find.byKey(const ValueKey('tab-3')));
    await t.pumpAndSettle();
    final data = find.text('My data');
    await t.scrollUntilVisible(
      data,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(data);
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    sizes.complete((null, 0));
    await t.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Statistics'), findsOneWidget);
  });

  testWidgets('List panel distinguishes loading, read error and deleted list', (
    t,
  ) async {
    var attempts = 0;
    final firstRead = Completer<void>();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      reminderChannel,
      (call) async => {'42': '{"kind":"list","list":"gone"}'},
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          listsProvider.overrideWith((ref) async* {
            if (++attempts == 1) {
              await firstRead.future;
              throw StateError('unavailable');
            }
            yield const [];
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: [Strings.delegate],
          home: PanelSettings('42'),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('List deleted'), findsNothing);
    firstRead.complete();
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('List deleted'), findsNothing);
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('List deleted'), findsOneWidget);
  });

  for (final (kind, label) in [
    ('list', 'Hide task and list names'),
    ('week', 'Hide reminder times'),
    ('focus', 'Hide task name'),
  ]) {
    testWidgets('$kind panel uses its own privacy control and saves once', (
      t,
    ) async {
      final saved = <Map>[];
      final response = Completer<void>();
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        reminderChannel,
        (call) async {
          if (call.method == 'panels') {
            return {
              '42': jsonEncode({'kind': kind}),
            };
          }
          if (call.method == 'setPanel') {
            saved.add(call.arguments as Map);
            await response.future;
          }
          return null;
        },
      );
      await start(
        t,
        MaterialApp(
          localizationsDelegates: const [Strings.delegate],
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PanelSettings('42')),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pump();
      expect(saved.single['id'], '42');
      expect(jsonDecode(saved.single['config']), {
        'kind': kind,
        'hidden': true,
      });
      response.complete();
      await t.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    });
  }
}
