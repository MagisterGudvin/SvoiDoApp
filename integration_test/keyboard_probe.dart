import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/features/tasks/composer.dart';

/// Observe the actual Android window, without synthesizing insets or typing.
/// Sample the last changed inset rather than including the settling delay.
class _InsetsProbe with WidgetsBindingObserver {
  _InsetsProbe(this.tester);

  final WidgetTester tester;
  final clock = Stopwatch();
  double bottom = 0;
  int? first, last, focus;
  int changes = 0;
  bool opening = false;

  void start() {
    bottom = tester.view.viewInsets.bottom;
    first = last = focus = null;
    changes = 0;
    clock
      ..reset()
      ..start();
  }

  void focusChanged() {
    if (!clock.isRunning) return;
    final field = FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>();
    if ((field != null) == opening) focus ??= clock.elapsedMilliseconds;
  }

  @override
  void didChangeMetrics() {
    final next = tester.view.viewInsets.bottom;
    if (next == bottom) return;
    bottom = next;
    first ??= clock.elapsedMilliseconds;
    last = clock.elapsedMilliseconds;
    changes++;
  }

  Future<bool> measure(Finder target, int run, bool opening) async {
    final point = tester.getCenter(target);
    this.opening = opening;
    start();
    await tester.tapAt(point);
    while (clock.elapsedMilliseconds < 5000) {
      await tester.pump(const Duration(milliseconds: 16));
      final end = last;
      if (end != null &&
          (bottom > 0) == opening &&
          clock.elapsedMilliseconds - end > 400) {
        break;
      }
    }
    clock.stop();
    final ok = last != null && (bottom > 0) == opening;
    debugPrint(
      'IME_PROBE run=$run action=${opening ? "open" : "close"} '
      'focusMs=$focus firstMs=$first lastMs=$last changes=$changes '
      'bottomPx=$bottom observed=$ok',
    );
    return ok;
  }
}

Future<void> measureKeyboard(WidgetTester tester) async {
  final binding = tester.binding as LiveTestWidgetsFlutterBinding;
  final policy = binding.framePolicy;
  final observer = _InsetsProbe(tester);
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  binding.addObserver(observer);
  FocusManager.instance.addListener(observer.focusChanged);
  try {
    for (var run = 1; run <= 4; run++) {
      final shown = await observer.measure(
        find.byTooltip('Add a task').hitTestable().first,
        run,
        true,
      );
      await tester.pumpAndSettle();
      final close = find.byTooltip('Close').first;
      await tester.ensureVisible(close);
      await tester.pumpAndSettle();
      if (shown) {
        final hidden = await observer.measure(close, run, false);
        if (!hidden) break;
      } else {
        await tester.tap(close);
      }
      await tester.pumpAndSettle();
      expect(find.byType(QuickTaskComposer), findsNothing);
      if (!shown) break;
    }
  } finally {
    FocusManager.instance.removeListener(observer.focusChanged);
    binding.removeObserver(observer);
    binding.framePolicy = policy;
  }
}
