import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/app/reading.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/home/list_symbols.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/settings/wall_settings.dart';

void main() {
  Future<WorkspaceDatabase> start(WidgetTester tester) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await db.createLocalProfile();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Search icons, save colour and replace with a keyboard emoji', (
    tester,
  ) async {
    final db = await start(tester);
    await tap(tester, find.byKey(const ValueKey('tasks-more')));
    await tap(tester, find.byKey(const ValueKey('manage-lists')));
    await tap(tester, find.text('New list'));
    await tester.enterText(find.byType(TextField), 'Reading');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Icon'));
    await tap(tester, find.byTooltip('Mint'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'boo');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.home_outlined), findsNothing);
    await tap(tester, find.bySemanticsLabel('Books'));
    await tap(tester, find.text('Create'));
    expect((await db.select(db.taskLists).getSingle()).symbol, 'icon:books:2');
    expect(find.text('Reading'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('tasks-more')));
    await tap(tester, find.byKey(const ValueKey('manage-lists')));
    expect(find.byIcon(Icons.menu_book_rounded), findsOneWidget);
    await tester.ensureVisible(find.text('Reading'));
    await tester.longPress(find.text('Reading'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Icon'));
    await tap(tester, find.text('Emoji'));
    await tester.enterText(find.byType(TextField), '👩🏽‍🚀');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Use this emoji'));
    await tap(tester, find.text('Save'));
    expect((await db.select(db.taskLists).getSingle()).symbol, '👩🏽‍🚀');
    await tap(tester, find.text('Reading'));
    expect(
      tester.widget<ListSymbol>(find.byType(ListSymbol)).symbol,
      '👩🏽‍🚀',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
  testWidgets(
    '320 dp, large system text, preview, save and reset global spacing',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final db = await start(tester);
      await tap(tester, find.byTooltip('Profile menu'));
      await tap(tester, find.text('Settings').last);
      await tap(tester, find.text('Appearance'));
      final slider = find.byType(Slider).first;
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.drag(slider, const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.text('Text size · 130%'), findsOneWidget);
      await tap(tester, find.text('Spacious'));
      expect(await db.select(db.appearanceSettings).get(), isEmpty);
      Future<void> scrollTo(String name) async {
        await tester.scrollUntilVisible(
          find.text(name),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tap(tester, find.text(name));
      }

      await scrollTo('Save');
      final saved = readVisual(
        (await db.select(db.appearanceSettings).getSingle()).visual,
      );
      expect((saved.percent, saved.spacing), (130, 1));
      final element = tester.element(find.byType(Scaffold).first);
      expect(MediaQuery.textScalerOf(element).scale(10), closeTo(17.55, .001));
      expect(ReadingLayout.spacingOf(element), 1);
      await tap(tester, find.text('Appearance'));
      await scrollTo('Reset appearance');
      await scrollTo('Save');
      expect(
        ReadingLayout.spacingOf(tester.element(find.byType(Scaffold).first)),
        0,
      );
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(Scaffold).first))
            .scale(10),
        closeTo(13.5, .001),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
  test('Existing v6 settings default to system text and standard spacing', () {
    final value = readVisual(
      '{"kind":"builtin","motif":7,"first":0,"second":0,"angle":0,"zoom":100,"x":0,"y":0,"blur":0,"shade":0,"brightness":100}',
    );
    expect((value.percent, value.spacing, value.wall.motif), (100, 0, 7));
    expect(const AppearanceStyle().percent, 100);
  });
}
