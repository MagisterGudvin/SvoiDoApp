import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/files/files.dart' show fileChannel;
import 'package:svoido/features/settings/data_summary.dart';

void main() {
  Future<void> start(
    WidgetTester t,
    Widget child, {
    Future<(int?, int?)> Function()? sizes,
    bool distinctColors = false,
  }) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(setup: configureSqlite),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    if (distinctColors) {
      final store = AppearanceStore(db);
      await store.set('view/all', const AppearanceStyle(accent: 2));
      await store.set('view/planned', const AppearanceStyle(accent: 3));
    }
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

  testWidgets('Dock follows section colors through interrupted transitions', (
    t,
  ) async {
    await start(t, const SvoiDoApp(), distinctColors: true);
    Finder tab(int i) => find.byKey(ValueKey('tab-$i'));
    final pill = find.byKey(const ValueKey('dock-indicator'));
    Color color() =>
        (t.widget<DecoratedBox>(pill).decoration as ShapeDecoration).color!;
    Color accent(int i) => SvoiDoDesign.tabIndicator(
      SvoiDoDesign.theme(Brightness.dark, accent: i).colorScheme,
    ).color!;
    expect(color(), accent(2));
    await t.tap(tab(2));
    await t.pump();
    expect(color(), accent(2));
    await t.pump(const Duration(milliseconds: 75));
    final mid = color();
    expect(mid, isNot(accent(2)));
    expect(mid, isNot(accent(3)));
    await t.tap(tab(3));
    await t.pump();
    expect(color(), mid);
    await t.pumpAndSettle();
    expect(color(), accent(1));
    await t.tap(tab(2));
    await t.pumpAndSettle();
    expect(color(), accent(3));
    await t.tap(tab(0));
    await t.pumpAndSettle();
    expect(color(), accent(2));
  });

  testWidgets('Profile updates the dock avatar across retained pages', (
    t,
  ) async {
    await start(t, const SvoiDoApp());
    final avatar = find.byKey(const ValueKey('dock-avatar'));
    expect(
      find.descendant(of: find.byType(AppBar), matching: avatar),
      findsNothing,
    );
    expect(
      find.descendant(
        of: avatar,
        matching: find.byIcon(Icons.person_outline_rounded),
      ),
      findsOneWidget,
    );
    await t.tap(avatar);
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await t.tap(find.text('Display name'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'мария');
    await t.tap(find.text('Save name'));
    await t.pumpAndSettle();
    expect(find.text('мария'), findsOneWidget);
    for (final index in [2, 0, 3]) {
      await t.tap(find.byKey(ValueKey('tab-$index')));
      await t.pumpAndSettle();
      expect(
        find.descendant(of: avatar, matching: find.text('М')),
        findsOneWidget,
      );
      expect(t.getSize(avatar), const Size.square(24));
    }
    t.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(
      t.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('dock-shade')), findsNothing);
  });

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
}
