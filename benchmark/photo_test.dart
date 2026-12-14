import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/features/settings/photo_store.dart';

void main() {
  test('wallpaper validation under a periodic isolate probe', () async {
    final dir = await Directory.systemTemp.createTemp('svoido-perf');
    addTearDown(() => dir.delete(recursive: true));
    final store = PhotoStore(() async => dir);
    final bytes = Uint8List(4 * 1024 * 1024);
    final id = PhotoStore.digest(bytes);
    await store.put(id, bytes);
    final stalls = <int>[], times = <int>[];
    for (var i = 0; i < 8; i++) {
      final w = Stopwatch()..start();
      var last = 0, gap = 0;
      void sample() {
        final now = w.elapsedMicroseconds;
        if (now - last > gap) gap = now - last;
        last = now;
      }

      final probe = Timer.periodic(
        const Duration(milliseconds: 2),
        (_) => sample(),
      );
      try {
        final result = await store.load(id);
        sample();
        if (i > 0) {
          times.add(w.elapsedMicroseconds);
          stalls.add(gap);
        }
        expect(result?.length, bytes.length);
      } finally {
        probe.cancel();
      }
    }
    times.sort();
    stalls.sort();
    stdout.writeln('BENCH 4MiB loadUs=${times[3]} maxProbeGapUs=${stalls[3]}');
  });
}
