import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Launch offline, finish onboarding and capture a task on Android',
    (tester) async {
      app.main();
      await tester.pumpAndSettle();
      if (find.text('Get started').evaluate().isNotEmpty) {
        await tester.tap(find.text('Get started'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue on this device'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Local profile'), findsOneWidget);
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add a task'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Android smoke task',
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Save task'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      final task = find.text('Android smoke task').first;
      expect(task, findsOneWidget);
      await tester.tap(task);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a step'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Review materials');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Review materials'), findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      await tester.tap(find.byTooltip('Mark important'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove importance'), findsAtLeastNWidgets(1));
      await tester.tap(find.byTooltip('Complete').first);
      await tester.pumpAndSettle();
      final completed = find.textContaining('Completed (').first;
      await tester.ensureVisible(completed);
      await tester.tap(completed);
      await tester.pumpAndSettle();
      expect(find.text('Android smoke task'), findsAtLeastNWidgets(1));
      expect(find.byTooltip('Reopen'), findsAtLeastNWidgets(1));
    },
  );
}
