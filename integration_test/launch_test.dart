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
      if (find.text('On this device').evaluate().isNotEmpty) {
        await tester.tap(find.text('On this device'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Local profile'), findsOneWidget);
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a task'));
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
      expect(find.text('Android smoke task'), findsAtLeastNWidgets(1));
    },
  );
}
