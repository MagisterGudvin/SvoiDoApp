import 'package:svoido/app/backdrop.dart';
import 'package:svoido/features/profile/yandex_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/main.dart' as app;

import 'keyboard_probe.dart';

// The instrumentation APK has its own Dart root library.
@pragma('vm:entry-point')
Future<void> backgroundSync() => app.backgroundSync();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Launch offline, finish onboarding and capture a task on Android',
    (tester) async {
      Future<void> waitFor(Finder finder) async {
        final deadline = DateTime.now().add(const Duration(seconds: 20));
        while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsAtLeastNWidgets(1));
      }

      Future<void> tap(Finder finder) async {
        await waitFor(finder);
        if (finder.hitTestable().evaluate().isEmpty) {
          await tester.ensureVisible(finder.first);
        }
        await waitFor(finder.hitTestable());
        await tester.tap(finder.hitTestable().first);
      }

      app.main();
      await tester.pumpAndSettle();
      if (find.byKey(const ValueKey('tab-0')).evaluate().isEmpty) {
        await waitFor(find.text('Get started'));
        await tap(find.text('Get started'));
        await tester.pumpAndSettle();
        await tap(find.text('Continue on this device'));
        await tester.pumpAndSettle();
      }
      await waitFor(find.byKey(const ValueKey('tab-0')));
      await waitFor(find.byKey(const ValueKey('dock-avatar')));
      expect(find.bySemanticsLabel(RegExp('Local profile')), findsOneWidget);
      await tester.pumpAndSettle();
      await measureKeyboard(tester);
      // Only the probe above uses the device IME. Mixing tester.enterText
      // with a live input connection can replace the injected text.
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
      final account = await accountChannel.invokeMapMethod<String, String>(
        'status',
      );
      expect(account?['state'], anyOf('disabled', 'local'));
      await tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('manage-lists')));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tap(find.text('List templates').last);
      await tester.pumpAndSettle();
      await tap(find.textContaining('Home and family'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField),
        'Prepare lunch\nBuy apples',
      );
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tap(find.text('Icon'));
      await tester.pumpAndSettle();
      await tap(find.text('Icons'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'books');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tap(find.byIcon(Icons.menu_book_rounded));
      await tester.pumpAndSettle();
      await waitFor(find.text('Prepare lunch\nBuy apples'));
      await waitFor(find.byIcon(Icons.menu_book_rounded));
      await tap(find.text('Create'));
      await tester.pumpAndSettle();
      await waitFor(find.text('Buy apples'));
      await waitFor(find.byIcon(Icons.menu_book_rounded));
      await waitFor(find.text('Prepare lunch'));
      await tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tap(find.text('Use app appearance'));
      await tester.pumpAndSettle();
      await tap(find.text('Separate styles'));
      await tester.pumpAndSettle();
      await tap(find.text('Light style'));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Mint'));
      await tester.pumpAndSettle();
      await tap(find.text('Dark style'));
      await tester.pumpAndSettle();
      await tap(find.text('Background'));
      await tester.pumpAndSettle();
      await tap(find.text('Gradients'));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Lagoon'));
      await tester.pumpAndSettle();
      await tap(find.text('Save appearance'));
      await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('smart-view/day')));
      await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      await tap(find.text('Suggestions'));
      await tester.pumpAndSettle();
      await waitFor(find.text('Prepare lunch'));
      await tap(find.byTooltip('Add to My Day'));
      await tester.pumpAndSettle();
      await waitFor(
        find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == 'Close' && w.onPressed != null,
        ),
      );
      await tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await waitFor(find.text('Prepare lunch'));
      await tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('manage-lists')));
      await tester.pumpAndSettle();
      await tap(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.text('Tasks'),
        ),
      );
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Add a task'));
      await tester.pumpAndSettle();
      await waitFor(find.byType(TextField));
      await tester.enterText(
        find.byType(TextField).first,
        'Android smoke task',
      );
      await tester.pump();
      await tap(find.byTooltip('Save draft'));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Add a task'));
      await tester.pumpAndSettle();
      await waitFor(find.text('Android smoke task'));
      await tap(find.byTooltip('Save task'));
      await tester.pumpAndSettle();
      await waitFor(
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.enabled == true && w.controller?.text == '',
        ),
      );
      await tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      final task = find.text('Android smoke task');
      await waitFor(task);
      await tap(task);
      await tester.pumpAndSettle();
      await tap(find.text('Add a step'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Review materials');
      await tester.pump();
      await tap(find.text('Save').last);
      await tester.pumpAndSettle();
      await waitFor(find.text('Review materials'));
      await tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await waitFor(
        find.byWidgetPredicate((w) => w is Checkbox && w.value == true),
      );
      await tap(find.byTooltip('Mark important'));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      await waitFor(find.byTooltip('Add a task'));
      await waitFor(find.byTooltip('Remove importance'));
      await tester.drag(task.first, const Offset(220, 0));
      await tester.pumpAndSettle();
      final card = find.ancestor(
        of: task,
        matching: find.byType(TaskCardSurface),
      );
      final complete = find.descendant(
        of: card,
        matching: find.byTooltip('Complete'),
      );
      await tap(complete);
      await waitFor(find.text('Task completed'));
      await tap(find.text('Undo'));
      await tester.pumpAndSettle();
      await tap(complete);
      await tester.pumpAndSettle();
      final completed = find.textContaining('Completed (');
      await waitFor(completed);
      await tap(completed);
      await tester.pumpAndSettle();
      expect(find.text('Android smoke task'), findsAtLeastNWidgets(1));
      expect(find.byTooltip('Reopen'), findsAtLeastNWidgets(1));
      await tap(task.first);
      await tester.pumpAndSettle();
      await tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tap(find.text('Delete').last);
      // Waiting for all frames would also wait out the undo countdown.
      await waitFor(find.text('Task deleted'));
      await tap(find.text('Undo'));
      await waitFor(find.text('Android smoke task'));
      await waitFor(find.byTooltip('Reopen'));
      await tap(find.byTooltip('Add a task'));
      await tester.pumpAndSettle();
      await waitFor(find.byType(TextField));
      await tester.enterText(find.byType(TextField).first, 'Water plants');
      await tester.pumpAndSettle();
      await tap(find.text('Reminder'));
      await tester.pumpAndSettle();
      await tap(find.text('In an hour'));
      await tester.pumpAndSettle();
      await tap(find.text('Repeat'));
      await tester.pumpAndSettle();
      await tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Save task'));
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await waitFor(find.text('Water plants'));
      await waitFor(find.textContaining('Weekly', findRichText: true));
      await tap(find.byTooltip('Complete'));
      await tester.pumpAndSettle();
      await waitFor(find.byTooltip('Complete'));
      await waitFor(find.text('Water plants'));
    },
  );
}
