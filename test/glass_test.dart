import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/glass.dart';

void main() {
  testWidgets('Header and dock dim sharp stripes with mirrored gradients', (
    t,
  ) async {
    final key = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 96,
              height: 240,
              child: Stack(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < 24; i++)
                        SizedBox(
                          width: 4,
                          height: 240,
                          child: ColoredBox(
                            color: i.isEven ? Colors.white : Colors.black,
                          ),
                        ),
                    ],
                  ),
                  for (final bottom in [false, true])
                    Align(
                      alignment: bottom
                          ? Alignment.bottomCenter
                          : Alignment.topCenter,
                      child: GlassPanel(
                        bottom: bottom,
                        dockShade: bottom,
                        child: const SizedBox(width: 96, height: 72),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final pixels = await t.runAsync(() async {
      final image = await boundary.toImage();
      try {
        return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      } finally {
        image.dispose();
      }
    });
    int red(int x, int y) => pixels!.getUint8((96 * y + x) * 4);
    for (final bottom in [false, true]) {
      int contrast(int y) {
        final row = bottom ? 239 - y : y;
        return (red(49, row) - red(53, row)).abs();
      }

      expect(contrast(0), inInclusiveRange(218, 225));
      expect(contrast(36), greaterThan(contrast(0)));
      expect(contrast(72), greaterThan(contrast(36)));
      expect(contrast(84), 255);
      for (var y = 0; y <= 84; y++) {
        expect(red(53, bottom ? 239 - y : y), 0);
        expect(red(49, y), closeTo(red(49, 239 - y), 1));
      }
    }
  });

  testWidgets(
    'Scrolling rows fade below the toolbar and never show through its title',
    (t) async {
      final key = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: const GlassScaffold(
              backgroundColor: Colors.black,
              appBar: PreferredSize(
                preferredSize: Size.fromHeight(56),
                child: SizedBox.expand(),
              ),
              body: ColoredBox(color: Colors.white, child: SizedBox.expand()),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final pixels = await t.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return [
            for (final y in [36, 48, 55, 62, 68])
              data.getUint8((image.width * y + 10) * 4),
          ];
        } finally {
          image.dispose();
        }
      });
      expect(pixels, [0, 0, 0, inInclusiveRange(100, 160), 255]);
    },
  );

  testWidgets('Glass panels leave both ends and focused rows reachable', (
    t,
  ) async {
    Future<void> show(bool highContrast) async {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              highContrast: highContrast,
            ),
            child: GlassScaffold(
              appBar: AppBar(title: const Text('Title')),
              bottomNavigationBar: const SizedBox(
                height: 100,
                width: double.infinity,
              ),
              body: GlassList(
                padding: EdgeInsets.zero,
                children: [
                  for (int i = 0; i < 20; i++)
                    SizedBox(height: 60, child: Center(child: Text('Row $i'))),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    await show(false);
    final top = find.byType(GlassPanel).first;
    final bottom = find.byType(GlassPanel).last;
    expect(
      t.getTopLeft(find.text('Row 0')).dy,
      greaterThanOrEqualTo(t.getBottomLeft(top).dy),
    );
    await t.ensureVisible(find.text('Row 7'));
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.text('Row 7')).dy,
      closeTo(t.getBottomLeft(top).dy, 0.5),
    );
    await t.drag(find.byType(ListView), const Offset(0, -1200));
    await t.pumpAndSettle();
    expect(
      t.getBottomLeft(find.text('Row 19')).dy,
      lessThanOrEqualTo(t.getTopLeft(bottom).dy),
    );
    await show(true);
    final filters = t.widgetList<BackdropFilter>(find.byType(BackdropFilter));
    expect(filters.length, 1);
    expect(find.byKey(const ValueKey("header-shade")), findsNothing);
    expect(filters.every((filter) => !filter.enabled), isTrue);
  });
}
