import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/settings/wall_settings.dart';

void main() {
  test(
    'A light-only image remains referenced through smart list overrides',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.createLocalProfile();
      final store = AppearanceStore(db);
      final image = 'a' * 64;
      final light = AppearanceStyle(
        accent: 3,
        opacity: 62,
        pattern: 2,
        rgb: 0x123456,
        wall: defaultWall.change(kind: WallKind.photo, image: image, zoom: 145),
      );
      final pair = AppearanceStyle(
        accent: 4,
        light: light,
        percent: 120,
        spacing: -1,
      );
      await store.set(null, pair);
      expect(await store.watch('view/day').first, pair);
      await store.set('view/day', pair);
      await store.set(null, const AppearanceStyle());
      expect(await store.usesPhoto(image), isTrue);
      expect((await store.watch('view/day').first).light, light);
      await store.reset('view/day');
      expect(await store.usesPhoto(image), isFalse);
      expect((await store.watch('view/day').first).light, isNull);
    },
  );

  testWidgets(
    'Independent drafts follow system brightness and can be linked again',
    (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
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
            190,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Profile menu'));
      await tap(find.text('Settings').last);
      await tap(find.text('Appearance'));
      await tap(find.text('System default'));
      await tap(find.text('Separate styles'));
      await tap(find.byTooltip('Blue'));
      await tap(find.text('Light style'));
      await tap(find.byTooltip('Mint'));
      expect(await db.select(db.appearanceSettings).get(), isEmpty);
      await tap(find.text('Save'));
      Color primary() =>
          Theme.of(tester.element(find.widgetWithText(AppBar, 'Settings')))
              .colorScheme
              .primary;
      expect(primary(), SvoiDoDesign.accents[1]);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(primary(), SvoiDoDesign.lightAccents[2]);
      await tap(find.text('Appearance'));
      await tap(find.text('Separate styles'));
      await tap(find.text('Save'));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(primary(), SvoiDoDesign.accents[2]);
      expect(
        (await db.select(db.appearanceSettings).getSingle()).visual,
        isNot(contains('"light"')),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}
