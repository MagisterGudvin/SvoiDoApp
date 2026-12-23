import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Holding controls paints no touch overlay in $brightness', (
      t,
    ) async {
      final key = GlobalKey();
      var taps = 0;
      void tap() => taps++;
      await t.pumpWidget(
        MaterialApp(
          theme: SvoiDoDesign.theme(brightness),
          home: DefaultTabController(
            length: 2,
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 320,
                  child: Material(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TabBar(
                          tabs: [
                            Tab(text: 'First'),
                            Tab(text: 'Second'),
                          ],
                        ),
                        ListTile(title: const Text('List'), onTap: tap),
                        Row(
                          children: [
                            IconButton(
                              onPressed: tap,
                              icon: const Icon(Icons.add),
                            ),
                            FilledButton(
                              onPressed: tap,
                              child: const Text('Add'),
                            ),
                            TextButton(
                              onPressed: tap,
                              child: const Text('Edit'),
                            ),
                          ],
                        ),
                        OutlinedButton(
                          onPressed: tap,
                          child: const Text('Back'),
                        ),
                        ActionChip(onPressed: tap, label: const Text('Chip')),
                        Checkbox(value: false, onChanged: (_) => tap()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      Future<List<int>?> pixels() => t.runAsync(() async {
        final image = await boundary.toImage();
        try {
          return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
              .buffer
              .asUint8List();
        } finally {
          image.dispose();
        }
      });
      final before = (await pixels())!;
      for (final type in [
        Tab,
        ListTile,
        IconButton,
        FilledButton,
        TextButton,
        OutlinedButton,
        ActionChip,
        Checkbox,
      ]) {
        final press = await t.startGesture(t.getCenter(find.byType(type).last));
        await t.pump();
        await t.pump(const Duration(milliseconds: 180));
        await t.pump(const Duration(milliseconds: 100));
        expect(listEquals(before, await pixels()), isTrue, reason: '$type');
        await press.cancel();
        await t.pumpAndSettle();
      }
      expect(taps, 0);
      await t.tap(find.byType(FilledButton));
      expect(taps, 1);
    });
  }
}
