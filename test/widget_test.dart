import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/main.dart';

void main() {
  testWidgets('Boots the local Android shell without network or credentials', (
    tester,
  ) async {
    await tester.pumpWidget(const SvoiDoApp());
    await tester.pumpAndSettle();
    expect(find.text('SvoiDo'), findsOneWidget);
    expect(find.text('Your tasks. Your rules.'), findsOneWidget);
  });
}
