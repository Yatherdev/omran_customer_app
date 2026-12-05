import 'package:flutter_test/flutter_test.dart';
import 'package:omran_customer/main.dart';

void main() {
  testWidgets('App shell smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const OmranApp());
    expect(find.text('عمران'), findsOneWidget);
  });
}
