import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/settings/photo_store.dart';
import 'package:svoido/features/settings/wall_settings.dart';

void main() {
  test(
    'Large wallpaper validation preserves bytes and rejects damaged files',
    () async {
      final dir = await Directory.systemTemp.createTemp('photo-worker');
      addTearDown(() => dir.delete(recursive: true));
      final store = PhotoStore(() async => dir);
      final bytes = Uint8List(256 * 1024)..last = 13;
      final id = await PhotoStore.checksum(bytes);
      expect(id, PhotoStore.digest(bytes));
      await store.put(id, bytes);
      expect(await store.load(id), bytes);
      bytes.last = 1;
      await File('${dir.path}/wallpapers/$id.jpg').writeAsBytes(bytes);
      expect(await store.load(id), isNull);
      await expectLater(store.put(id, bytes), throwsFormatException);
    },
  );
  testWidgets(
    'Reading a saved background skips the default pattern and keeps the editor alive',
    (tester) async {
      final styles = StreamController<AppearanceStyle>();
      addTearDown(styles.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appearanceProvider('view/day').overrideWith((ref) => styles.stream),
          ],
          child: const MaterialApp(
            home: Material(
              child: DayBackdrop(listId: 'view/day', child: TextField()),
            ),
          ),
        ),
      );
      final stack = find
          .descendant(of: find.byType(Wallpaper), matching: find.byType(Stack))
          .first;
      Widget background() =>
          (tester.widget<Stack>(stack).children.first as Positioned).child;
      expect(background(), isA<ColoredBox>());
      await tester.enterText(find.byType(TextField), 'Draft');
      styles.add(
        AppearanceStyle(wall: defaultWall.change(kind: WallKind.gradient)),
      );
      await tester.pumpAndSettle();
      expect(background(), isA<DecoratedBox>());
      expect(find.text('Draft'), findsOneWidget);
    },
  );

  test('v5 upgrade preserves old themes, smart overrides and file references survive restart', () async {
    final dir = await Directory.systemTemp.createTemp('visual');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.db');
    final fixture = jsonDecode(
      await File('test/schema/drift_schema_v5.json').readAsString(),
    ) as Map;
    final old = sqlite3.open(file.path);
    try {
      for (final entry in fixture['fixed_sql'] as List) {
        old.execute(
          (entry['sql'] as List).singleWhere(
                (s) => s['dialect'] == 'sqlite',
              )['sql']
              as String,
        );
      }
      old.execute(
        """PRAGMA user_version=5;
 INSERT INTO local_identity(slot,profile_id,device_id) VALUES(1,'p','d');
 INSERT INTO task_lists(id,name) VALUES('l','Work');
 INSERT INTO appearance_settings(scope,accent,pattern,opacity) VALUES('app',2,1,79);
 INSERT INTO appearance_settings(scope,list_id,accent,pattern,opacity) VALUES('list/l','l',3,4,91);""",
      );
    } finally {
      old.close();
    }
    var db = WorkspaceDatabase(NativeDatabase(file));
    var store = AppearanceStore(db);
    const global = AppearanceStyle(accent: 2, pattern: 1, opacity: 79);
    expect(await store.watch('view/day').first, global);
    expect(
      await store.watch('l').first,
      const AppearanceStyle(accent: 3, pattern: 4, opacity: 91),
    );
    final photos = PhotoStore(() async => dir);
    final bytes = Uint8List.fromList(List.generate(120, (i) => i));
    final id = PhotoStore.digest(bytes);
    await photos.put(id, bytes);
    final style = AppearanceStyle(
      rgb: 0x001122,
      wall: defaultWall.change(
        kind: WallKind.photo,
        image: id,
        zoom: 166,
        blur: 4,
        x: -12,
        y: 56,
        shade: 22,
      ),
    );
    await store.set('view/day', style);
    expect(await store.watch('view/important').first, global);
    await db.close();
    db = WorkspaceDatabase(NativeDatabase(file));
    addTearDown(db.close);
    store = AppearanceStore(db);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await store.watch('view/day').first, style);
    expect(await store.usesPhoto(id), true);
    final event = (await db.select(db.syncOperations).getSingle()).fields;
    expect(event, contains(id));
    expect(event, isNot(contains(base64Encode(bytes))));
    expect(await photos.load(id), bytes);
    await File('${dir.path}/wallpapers/$id.jpg').writeAsString('corrupt');
    expect(await photos.load(id), isNull);
    await store.reset('view/day');
    expect(await store.watch('view/day').first, global);
    expect(await store.usesPhoto(id), false);
    await photos.remove(id);
    expect(await photos.load(id), isNull);
    await expectLater(photos.load('../outside'), throwsFormatException);
    expect(readVisual('broken').wall, defaultWall);
  });
  test('Extreme custom accents stay legible in both modes', () {
    for (final rgb in [0, 0xffffff, 0x005500, 0xaaaaaa, 0xff22bb, 0x1e6ae1]) {
      for (final brightness in Brightness.values) {
        final colors = SvoiDoDesign.theme(brightness, rgb: rgb).colorScheme;
        final a = colors.primary.computeLuminance() + .05;
        for (final other in [colors.surface, colors.onPrimary]) {
          final b = other.computeLuminance() + .05;
          expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
        }
      }
    }
  });
  testWidgets(
    'Custom HEX and gradient apply to My Day only, preview writes no tasks',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(const ValueKey('smart-view/day')));
      await tap(find.byTooltip('More'));
      await tap(find.text('Appearance'));
      await tap(find.text('Use app appearance'));
      await tap(find.byTooltip('Add a task'));
      expect(find.text('Task title'), findsOneWidget);
      expect(await db.select(db.tasks).get(), isEmpty);
      await tap(find.byTooltip('Custom colour'));
      await tester.enterText(find.byType(TextField), '#GG');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save').last,
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextField), '#2CDDB8');
      await tester.pumpAndSettle();
      await tap(find.text('Save').last);
      await tap(find.text('Background'));
      await tap(find.text('Gradients'));
      await tap(find.byTooltip('Lagoon'));
      expect(await db.select(db.appearanceSettings).get(), isEmpty);
      await tap(find.text('Save appearance'));
      final row = await db.select(db.appearanceSettings).getSingle();
      expect(row.scope, 'view/day');
      final style = readVisual(row.visual);
      expect(style.rgb, 0x2cddb8);
      expect(style.wall.kind, WallKind.gradient);
      expect(style.wall.second, 0x39c8b7);

      expect(
        Theme.of(tester.element(find.byTooltip('Add a task')))
            .colorScheme
            .primary,
        const Color(0xff2cddb8),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
  testWidgets(
    'Wallpaper picker keeps imports private until Save and clears unused copies',
    (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      final photos = _TestPhotos();
      final bytes = File('docs/previews/modern-day-light.png')
          .readAsBytesSync();
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        imageChannel,
        (call) async => call.arguments == 'files' ? bytes : null,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(imageChannel, null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            photosProvider.overrideWithValue(photos),
          ],
          child: const SvoiDoApp(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(const ValueKey('smart-view/day')));
      await tap(find.byTooltip('More'));
      await tap(find.text('Appearance'));
      await tap(find.text('Use app appearance'));
      await tap(find.text('Background'));
      await tap(find.text('Images'));
      Rect buttonBounds(String name) => tester.getRect(
        find.ancestor(
          of: find.text(name),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      final gallery = buttonBounds('Choose a photo');
      final files = buttonBounds('From files');
      expect(files.left, gallery.left);
      expect(files.right, gallery.right);
      expect(files.top - gallery.bottom, 12);
      await tap(find.text('Choose a photo'));
      expect(find.text('Remove background'), findsNothing);
      await tap(find.text('From files'));
      expect(find.text('Remove background'), findsOneWidget);
      expect(
        buttonBounds('Remove background').top -
            buttonBounds('From files').bottom,
        12,
      );
      expect(photos.data, isEmpty);
      expect(find.text('Save appearance').hitTestable(), findsOneWidget);
      await tap(find.text('Save appearance'));
      final id = PhotoStore.digest(bytes);
      expect(photos.data.keys, [id]);
      expect(
        readVisual((await db.select(db.appearanceSettings).getSingle()).visual)
            .wall
            .image,
        id,
      );
      await tap(find.byTooltip('More'));
      await tap(find.text('Appearance'));

      await tap(find.text('Reset appearance'));
      await tap(find.text('Save'));
      expect(photos.data, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}

class _TestPhotos extends PhotoStore {
  _TestPhotos() : super(() async => throw StateError('Unexpected disk access'));
  final data = <String, Uint8List>{};
  @override
  Future<Uint8List?> load(String id) async => data[id];
  @override
  Future<void> put(String id, Uint8List bytes) async {
    data[id] = bytes;
  }

  @override
  Future<void> remove(String id) async {
    data.remove(id);
  }
}
