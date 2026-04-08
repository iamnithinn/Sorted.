import 'package:flutter_test/flutter_test.dart';
import 'package:sorted/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SortedApp());
    expect(find.byType(SortedApp), findsOneWidget);
  });
}
