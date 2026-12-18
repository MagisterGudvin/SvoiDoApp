import "package:crypto/crypto.dart";

import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/app/landscape.dart';

void main() {
  test('All persisted backgrounds render distinct previews at both brightness levels', () async {
    for (final dark in [false, true]) {
      final previews = <String>{};
      for (var id = 0; id < 12; id++) {
        final scene = LandscapePainter(id, dark, null);
        expect(scene.shouldRepaint(LandscapePainter(id, dark, null)), isFalse);
        expect(scene.shouldRepaint(LandscapePainter(id, !dark, null)), isTrue);
        final recorder = ui.PictureRecorder();
        scene.paint(ui.Canvas(recorder), const ui.Size(96, 82));
        final pic = recorder.endRecording();
        final image = await pic.toImage(96, 82);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        previews.add(sha256.convert(bytes!.buffer.asUint8List()).toString());
        image.dispose();
        pic.dispose();
      }
      expect(previews, hasLength(12));
    }
  });
}
