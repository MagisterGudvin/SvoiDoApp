import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/home/tab_settings.dart';
import 'package:svoido/l10n/strings.dart';

void main() {
  testWidgets('List read failure offers retry without leaving tab settings', (
    t,
  ) async {
    var attempts = 0;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          listsProvider.overrideWith((ref) {
            if (++attempts == 1) return Stream.error(StateError('unavailable'));
            return Stream.value(const []);
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: [Strings.delegate],
          home: TabSettings(),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('Retry'), findsOneWidget);
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(attempts, 2);
  });
}
