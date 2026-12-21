import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/glass.dart';

void main() {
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
    expect(filters.length, 2);
    expect(filters.every((filter) => !filter.enabled), isTrue);
  });
}
